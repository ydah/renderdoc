# frozen_string_literal: true

RSpec.describe RenderDoc::Application do
  subject(:application) { described_class.new(loader: loader, configuration: configuration) }

  let(:configuration) { RenderDoc::Configuration.new }
  let(:loader) { instance_double(RenderDoc::Native::Loader, load: api) }
  let(:api) { instance_double(RenderDoc::Native::API) }
  let(:calls) { [] }
  let(:responses) do
    {
      IsFrameCapturing: 0,
      EndFrameCapture: 1,
      DiscardFrameCapture: 1,
      SetCaptureOptionU32: 1,
      SetCaptureOptionF32: 1,
      GetOverlayBits: 0,
      IsTargetControlConnected: 0,
      ShowReplayUI: 0,
      LaunchReplayUI: 0,
      GetNumCaptures: 0
    }
  end

  before do
    allow(api).to receive(:call) do |name, *arguments|
      calls << [name, *arguments]
      response = responses[name]
      response.respond_to?(:call) ? response.call(*arguments) : response
    end
  end

  describe "attachment" do
    it "reports availability and reads the negotiated API version" do
      responses[:GetAPIVersion] = lambda do |major, minor, patch|
        major.write_int(1)
        minor.write_int(6)
        patch.write_int(2)
      end

      expect(application).to be_available
      expect(application.api_version).to eq([1, 6, 2])
      expect(loader).to have_received(:load).once
    end

    it "raises a helpful error by default when RenderDoc is not attached" do
      allow(loader).to receive(:load).and_return(nil)

      expect(application).not_to be_available
      expect { application.trigger_capture }.to raise_error(RenderDoc::NotAttachedError)
    end

    it "supports explicit no-op behavior when RenderDoc is not attached" do
      allow(loader).to receive(:load).and_return(nil)
      configuration.unavailable_behavior = :noop

      expect(application.capture { :rendered }).to eq(:rendered)
      expect(application.trigger_capture).to be(false)
      expect(application.captures).to eq([])
      expect(application.api_version).to be_nil
    end
  end

  describe "frame capture" do
    it "captures a block and returns its result" do
      result = application.capture(device: :device, window: :window, title: "Bloom") { :rendered }

      expect(result).to eq(:rendered)
      expect(calls).to eq([
        [:IsFrameCapturing],
        [:StartFrameCapture, :device, :window],
        [:SetCaptureTitle, "Bloom"],
        [:EndFrameCapture, :device, :window]
      ])
    end

    it "discards a capture and preserves an exception from the block" do
      error = Class.new(StandardError).new("render failed")

      expect { application.capture { raise error } }.to raise_error(error)
      expect(calls.map(&:first)).to eq(%i[IsFrameCapturing StartFrameCapture DiscardFrameCapture])
    end

    it "rejects nested captures and discards the outer capture" do
      expect do
        application.capture { application.capture { :nested } }
      end.to raise_error(RenderDoc::CaptureError, /already in progress/)

      expect(calls.map(&:first)).to eq(%i[IsFrameCapturing StartFrameCapture DiscardFrameCapture])
    end

    it "rejects a capture already started outside Ruby" do
      responses[:IsFrameCapturing] = 1

      expect { application.capture { :rendered } }.to raise_error(RenderDoc::CaptureError, /already in progress/)
      expect(calls.map(&:first)).to eq([:IsFrameCapturing])
    end

    it "raises when RenderDoc cannot save the capture" do
      responses[:EndFrameCapture] = 0

      expect { application.capture { :rendered } }.to raise_error(RenderDoc::CaptureError, /failed to save/)
    end
  end

  describe "capture commands" do
    it "uses the single and multi-frame entry points" do
      expect(application.trigger_capture).to be(true)
      expect(application.trigger_capture(frames: 3)).to be(true)

      expect(calls).to eq([[:TriggerCapture], [:TriggerMultiFrameCapture, 3]])
    end

    it "validates frame counts before calling the native API" do
      expect { application.trigger_capture(frames: 0) }.to raise_error(ArgumentError, /frames/)
      expect { application.trigger_capture(frames: 1.5) }.to raise_error(ArgumentError, /frames/)
      expect(calls).to be_empty
    end
  end

  describe "capture metadata" do
    let(:path_pointer) { FFI::MemoryPointer.from_string("captures/stagecraft") }

    it "gets and sets the capture path template" do
      responses[:GetCaptureFilePathTemplate] = path_pointer

      expect(application.capture_path_template).to eq("captures/stagecraft")
      expect(application.send(:capture_path_template=, "captures/new")).to be(true)
      expect(calls.last).to eq([:SetCaptureFilePathTemplate, "captures/new"])
    end

    it "enumerates captures with paths and UTC timestamps" do
      paths = ["/tmp/first.rdc", "/tmp/second.rdc"]
      responses[:GetNumCaptures] = paths.length
      responses[:GetCapture] = lambda do |index, buffer, path_length, timestamp|
        path = paths.fetch(index)
        path_length.write_uint32(path.bytesize + 1)
        timestamp.write_uint64(1_700_000_000 + index)
        buffer.write_string(path) unless buffer.null?
        1
      end

      captures = application.captures

      expect(captures.map(&:path)).to eq(paths)
      expect(captures.map(&:timestamp)).to eq([
        Time.at(1_700_000_000).utc,
        Time.at(1_700_000_001).utc
      ])
    end

    it "sets comments on the latest or a specified capture" do
      expect(application.send(:comments=, "latest")).to be(true)
      expect(application.set_capture_comments("specific", path: "/tmp/frame.rdc")).to be(true)

      expect(calls).to eq([
        [:SetCaptureFileComments, nil, "latest"],
        [:SetCaptureFileComments, "/tmp/frame.rdc", "specific"]
      ])
    end
  end

  describe "settings and UI" do
    it "maps option symbols and Ruby values to native calls" do
      expect(application.option(:api_validation, true)).to be(true)
      expect(application.option(:delay_for_debugger, 1.5)).to be(true)

      expect(calls).to eq([
        [:SetCaptureOptionU32, 2, 1],
        [:SetCaptureOptionF32, 5, 1.5]
      ])
    end

    it "maps capture key symbols to the generated enum values" do
      application.capture_keys = %i[f12 a]

      function, pointer, count = calls.last
      expect(function).to eq(:SetCaptureKeys)
      expect(count).to eq(2)
      expect(pointer.read_array_of_int(count)).to eq([272, 65])
    end

    it "rejects unknown options and keys" do
      expect { application.option(:unknown, true) }.to raise_error(ArgumentError, /capture option/)
      expect { application.capture_keys = [:escape] }.to raise_error(ArgumentError, /input button/)
    end

    it "controls the overlay and replay UI" do
      responses[:GetOverlayBits] = 1
      responses[:IsTargetControlConnected] = 1
      responses[:ShowReplayUI] = 1
      responses[:LaunchReplayUI] = 12_345

      expect(application.overlay).to be(true)
      expect(application.send(:overlay=, false)).to be(true)
      expect(application).to be_target_control_connected
      expect(application.show_replay_ui).to be(true)
      expect(application.launch_replay_ui(connect: false, command_line: "/tmp/frame.rdc")).to eq(12_345)

      expect(calls).to include([:MaskOverlayBits, 0, 0])
      expect(calls).to include([:LaunchReplayUI, 0, "/tmp/frame.rdc"])
    end
  end
end
