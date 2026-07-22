# frozen_string_literal: true

require_relative "renderdoc/version"
require_relative "renderdoc/errors"
require_relative "renderdoc/application"
require_relative "renderdoc/frame_trigger"

module RenderDoc
  class << self
    def configure(unavailable: nil)
      configuration.unavailable_behavior = unavailable if unavailable
      yield configuration if block_given?
      configuration
    end

    def available? = application.available?
    def api_version = application.api_version
    def capture(**arguments, &block) = application.capture(**arguments, &block)
    def trigger_capture(frames: 1) = application.trigger_capture(frames: frames)
    def capture_path_template = application.capture_path_template
    def capture_path_template=(path)
      application.capture_path_template = path
    end
    def captures = application.captures
    def launch_replay_ui(**arguments) = application.launch_replay_ui(**arguments)
    def target_control_connected? = application.target_control_connected?
    def show_replay_ui = application.show_replay_ui
    def comments=(comments)
      application.comments = comments
    end
    def set_capture_comments(comments, path: nil) = application.set_capture_comments(comments, path: path)
    def overlay = application.overlay
    def overlay=(enabled)
      application.overlay = enabled
    end

    def capture_keys=(keys)
      application.capture_keys = keys
    end

    def focus_toggle_keys=(keys)
      application.focus_toggle_keys = keys
    end
    def option(name, value) = application.option(name, value)
    def option_value(name, type: :uint32) = application.option_value(name, type: type)

    private

    def configuration
      @configuration ||= Configuration.new
    end

    def application
      @application ||= Application.new(configuration: configuration)
    end
  end
end
