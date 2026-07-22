# frozen_string_literal: true

# Generated from RenderDoc's renderdoc_app.h by script/generate_native_api.rb.
# Source: RenderDoc v1.25, RENDERDOC_API_1_6_0. Do not edit by hand.
module RenderDoc
  module Native
    API_VERSION = 10_600

    API_TABLE_FIELDS = %i[
      GetAPIVersion
      SetCaptureOptionU32
      SetCaptureOptionF32
      GetCaptureOptionU32
      GetCaptureOptionF32
      SetFocusToggleKeys
      SetCaptureKeys
      GetOverlayBits
      MaskOverlayBits
      RemoveHooks
      UnloadCrashHandler
      SetCaptureFilePathTemplate
      GetCaptureFilePathTemplate
      GetNumCaptures
      GetCapture
      TriggerCapture
      IsTargetControlConnected
      LaunchReplayUI
      SetActiveWindow
      StartFrameCapture
      IsFrameCapturing
      EndFrameCapture
      TriggerMultiFrameCapture
      SetCaptureFileComments
      DiscardFrameCapture
      ShowReplayUI
      SetCaptureTitle
    ].freeze

    FUNCTION_SIGNATURES = {
      GetAPIVersion: [:void, %i[pointer pointer pointer]],
      SetCaptureOptionU32: [:int, %i[int uint32]],
      SetCaptureOptionF32: [:int, %i[int float]],
      GetCaptureOptionU32: [:uint32, %i[int]],
      GetCaptureOptionF32: [:float, %i[int]],
      SetFocusToggleKeys: [:void, %i[pointer int]],
      SetCaptureKeys: [:void, %i[pointer int]],
      GetOverlayBits: [:uint32, []],
      MaskOverlayBits: [:void, %i[uint32 uint32]],
      RemoveHooks: [:void, []],
      UnloadCrashHandler: [:void, []],
      SetCaptureFilePathTemplate: [:void, %i[string]],
      GetCaptureFilePathTemplate: [:pointer, []],
      GetNumCaptures: [:uint32, []],
      GetCapture: [:uint32, %i[uint32 pointer pointer pointer]],
      TriggerCapture: [:void, []],
      IsTargetControlConnected: [:uint32, []],
      LaunchReplayUI: [:uint32, %i[uint32 string]],
      SetActiveWindow: [:void, %i[pointer pointer]],
      StartFrameCapture: [:void, %i[pointer pointer]],
      IsFrameCapturing: [:uint32, []],
      EndFrameCapture: [:uint32, %i[pointer pointer]],
      TriggerMultiFrameCapture: [:void, %i[uint32]],
      SetCaptureFileComments: [:void, %i[string string]],
      DiscardFrameCapture: [:uint32, %i[pointer pointer]],
      ShowReplayUI: [:uint32, []],
      SetCaptureTitle: [:void, %i[string]]
    }.freeze

    CAPTURE_OPTIONS = {
      allow_vsync: 0,
      allow_fullscreen: 1,
      api_validation: 2,
      debug_device_mode: 2,
      capture_callstacks: 3,
      capture_callstacks_only_draws: 4,
      capture_callstacks_only_actions: 4,
      delay_for_debugger: 5,
      verify_buffer_access: 6,
      verify_map_writes: 6,
      hook_into_children: 7,
      ref_all_resources: 8,
      save_all_initials: 9,
      capture_all_cmd_lists: 10,
      debug_output_mute: 11,
      allow_unsupported_vendor_extensions: 12
    }.freeze

    INPUT_BUTTONS = begin
      printable = ("0".."9").to_h { |key| [key.to_sym, key.ord] }
      printable.merge!(("a".."z").to_h { |key| [key.to_sym, key.upcase.ord] })

      special = %i[
        divide multiply subtract plus
        f1 f2 f3 f4 f5 f6 f7 f8 f9 f10 f11 f12
        home end insert delete page_up page_down backspace tab print_screen pause
      ].each_with_index.to_h { |key, index| [key, 0x101 + index] }

      printable.merge(special).freeze
    end
  end
end
