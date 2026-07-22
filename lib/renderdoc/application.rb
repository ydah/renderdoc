# frozen_string_literal: true

require "thread"
require "time"

require_relative "capture"
require_relative "configuration"
require_relative "native"
require_relative "settings"

module RenderDoc
  class Application
    include Settings

    UINT32_MAX = (2**32) - 1
    NULL_POINTER = FFI::Pointer::NULL

    def initialize(loader: Native::Loader.new, configuration: Configuration.new)
      @loader = loader
      @configuration = configuration
      @api_mutex = Mutex.new
      @capture_mutex = Mutex.new
      @capturing = false
    end

    def available?
      !load_api.nil?
    rescue VersionError
      false
    end

    def api_version
      with_api do |api|
        version = Array.new(3) { FFI::MemoryPointer.new(:int) }
        api.call(:GetAPIVersion, *version)
        version.map(&:read_int)
      end
    end

    def capture(device: nil, window: nil, title: nil)
      raise ArgumentError, "capture requires a block" unless block_given?

      api = api_or_nil
      return yield unless api

      begin_capture(api)
      begin
        api.call(:StartFrameCapture, device, window)
        api.call(:SetCaptureTitle, String(title)) if title
        result = yield
      rescue Exception # rubocop:disable Lint/RescueException -- native capture must always be discarded
        discard_capture(api, device, window)
        raise
      else
        ended = api.call(:EndFrameCapture, device, window)
        raise CaptureError, "RenderDoc failed to save the frame capture" if ended.zero?

        result
      ensure
        finish_capture
      end
    end

    def trigger_capture(frames: 1)
      unless frames.is_a?(Integer) && frames.positive? && frames <= UINT32_MAX
        raise ArgumentError, "frames must be an integer between 1 and #{UINT32_MAX}"
      end

      with_api(default: false) do |api|
        function = frames == 1 ? :TriggerCapture : :TriggerMultiFrameCapture
        arguments = frames == 1 ? [] : [frames]
        api.call(function, *arguments)
        true
      end
    end

    def capture_path_template
      with_api do |api|
        pointer = api.call(:GetCaptureFilePathTemplate)
        pointer.null? ? nil : pointer.read_string
      end
    end

    def capture_path_template=(path)
      with_api(default: false) do |api|
        api.call(:SetCaptureFilePathTemplate, String(path))
        true
      end
    end

    def captures
      with_api(default: []) do |api|
        api.call(:GetNumCaptures).times.map { |index| read_capture(api, index) }
      end
    end

    def launch_replay_ui(connect: true, command_line: nil)
      with_api(default: 0) do |api|
        api.call(:LaunchReplayUI, connect ? 1 : 0, command_line&.to_s)
      end
    end

    def target_control_connected?
      with_api(default: false) { |api| !api.call(:IsTargetControlConnected).zero? }
    end

    def show_replay_ui
      with_api(default: false) { |api| !api.call(:ShowReplayUI).zero? }
    end

    def comments=(comments)
      with_api(default: false) do |api|
        api.call(:SetCaptureFileComments, nil, String(comments))
        true
      end
    end

    def set_capture_comments(comments, path: nil)
      with_api(default: false) do |api|
        api.call(:SetCaptureFileComments, path&.to_s, String(comments))
        true
      end
    end

    private

    def load_api
      return @api if @api
      raise @version_error if @version_error

      @api_mutex.synchronize do
        return @api if @api
        raise @version_error if @version_error

        @api = @loader.load
      rescue VersionError => error
        @version_error = error
        raise
      end
    end

    def api_or_nil
      api = load_api
      return api if api
      return if @configuration.noop_when_unavailable?

      raise NotAttachedError
    end

    def with_api(default: nil)
      api = api_or_nil
      return default unless api

      yield api
    end

    def begin_capture(api)
      @capture_mutex.synchronize do
        if @capturing || !api.call(:IsFrameCapturing).zero?
          raise CaptureError, "a RenderDoc frame capture is already in progress"
        end

        @capturing = true
      end
    end

    def finish_capture
      @capture_mutex.synchronize { @capturing = false }
    end

    def discard_capture(api, device, window)
      api.call(:DiscardFrameCapture, device, window)
    rescue StandardError
      nil
    end

    def read_capture(api, index)
      path_length = FFI::MemoryPointer.new(:uint32)
      timestamp = FFI::MemoryPointer.new(:uint64)
      found = api.call(:GetCapture, index, NULL_POINTER, path_length, timestamp)
      raise CaptureError, "RenderDoc capture #{index} disappeared while enumerating" if found.zero?

      buffer = FFI::MemoryPointer.new(:char, [path_length.read_uint32 + 1, 2].max)
      path_length.write_uint32(buffer.size)
      found = api.call(:GetCapture, index, buffer, path_length, timestamp)
      raise CaptureError, "RenderDoc capture #{index} disappeared while reading its path" if found.zero?

      Capture.new(path: buffer.read_string, timestamp: Time.at(timestamp.read_uint64).utc)
    end
  end
end
