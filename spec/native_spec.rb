# frozen_string_literal: true

RSpec.describe RenderDoc::Native do
  describe RenderDoc::Native::APITable do
    it "matches the pointer layout of RENDERDOC_API_1_6_0" do
      expected_fields = %i[
        GetAPIVersion
        SetCaptureOptionU32 SetCaptureOptionF32
        GetCaptureOptionU32 GetCaptureOptionF32
        SetFocusToggleKeys SetCaptureKeys
        GetOverlayBits MaskOverlayBits
        RemoveHooks UnloadCrashHandler
        SetCaptureFilePathTemplate GetCaptureFilePathTemplate
        GetNumCaptures GetCapture TriggerCapture
        IsTargetControlConnected LaunchReplayUI SetActiveWindow
        StartFrameCapture IsFrameCapturing EndFrameCapture
        TriggerMultiFrameCapture SetCaptureFileComments DiscardFrameCapture
        ShowReplayUI SetCaptureTitle
      ]
      pointer_size = FFI.type_size(:pointer)

      expect(RenderDoc::Native::API_TABLE_FIELDS).to eq(expected_fields)
      expect(described_class.size).to eq(27 * pointer_size)
      RenderDoc::Native::API_TABLE_FIELDS.each_with_index do |field, index|
        expect(described_class.offset_of(field)).to eq(index * pointer_size)
      end
    end
  end

  describe RenderDoc::Native::Loader do
    let(:dynamic_library) { class_spy(FFI::DynamicLibrary) }

    it "does not try to load RenderDoc on macOS" do
      loader = described_class.new(platform: "arm64-darwin", dynamic_library: dynamic_library)

      expect(loader.load).to be_nil
      expect(dynamic_library).not_to have_received(:open)
    end

    it "uses RTLD_NOLOAD and requests API version 1.6.0 on Linux" do
      version = nil
      table_pointer = FFI::MemoryPointer.new(:pointer, RenderDoc::Native::API_TABLE_FIELDS.length)
      get_api = FFI::Function.new(:int, %i[int pointer]) do |requested_version, output|
        version = requested_version
        output.write_pointer(table_pointer)
        1
      end
      library = instance_double(FFI::DynamicLibrary)
      flags = FFI::DynamicLibrary::RTLD_NOW | FFI::DynamicLibrary::RTLD_NOLOAD

      allow(dynamic_library).to receive(:open).with("librenderdoc.so", flags).and_return(library)
      allow(library).to receive(:find_function).with("RENDERDOC_GetAPI").and_return(get_api)

      expect(described_class.new(platform: "x86_64-linux", dynamic_library: dynamic_library).load)
        .to be_a(RenderDoc::Native::API)
      expect(version).to eq(10_600)
    end

    it "returns nil when the RenderDoc module is not already loaded" do
      allow(dynamic_library).to receive(:open).and_raise(LoadError, "not loaded")

      expect(described_class.new(platform: "x86_64-linux", dynamic_library: dynamic_library).load).to be_nil
    end

    it "raises a version error when API 1.6.0 is unavailable" do
      get_api = FFI::Function.new(:int, %i[int pointer]) { |_version, _output| 0 }
      library = instance_double(FFI::DynamicLibrary, find_function: get_api)
      allow(dynamic_library).to receive(:open).and_return(library)

      expect { described_class.new(platform: "x86_64-linux", dynamic_library: dynamic_library).load }
        .to raise_error(RenderDoc::VersionError, /1\.6\.0/)
    end

    it "uses GetModuleHandle on Windows without opening renderdoc.dll" do
      windows_api = instance_double(RenderDoc::Native::WindowsAPI, renderdoc_api_pointer: nil)
      loader = described_class.new(
        platform: "x64-mingw-ucrt", dynamic_library: dynamic_library, windows_api: windows_api
      )

      expect(loader.load).to be_nil
      expect(windows_api).to have_received(:renderdoc_api_pointer)
      expect(dynamic_library).not_to have_received(:open)
    end
  end
end
