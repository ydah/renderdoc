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
      :allow_vsync => 0,
      :allow_fullscreen => 1,
      :api_validation => 2,
      :debug_device_mode => 2,
      :capture_callstacks => 3,
      :capture_callstacks_only_draws => 4,
      :capture_callstacks_only_actions => 4,
      :delay_for_debugger => 5,
      :verify_buffer_access => 6,
      :verify_map_writes => 6,
      :hook_into_children => 7,
      :ref_all_resources => 8,
      :save_all_initials => 9,
      :capture_all_cmd_lists => 10,
      :debug_output_mute => 11,
      :allow_unsupported_vendor_extensions => 12
    }.freeze

    INPUT_BUTTONS = {
      :"0" => 48,
      :"1" => 49,
      :"2" => 50,
      :"3" => 51,
      :"4" => 52,
      :"5" => 53,
      :"6" => 54,
      :"7" => 55,
      :"8" => 56,
      :"9" => 57,
      :a => 65,
      :b => 66,
      :c => 67,
      :d => 68,
      :e => 69,
      :f => 70,
      :g => 71,
      :h => 72,
      :i => 73,
      :j => 74,
      :k => 75,
      :l => 76,
      :m => 77,
      :n => 78,
      :o => 79,
      :p => 80,
      :q => 81,
      :r => 82,
      :s => 83,
      :t => 84,
      :u => 85,
      :v => 86,
      :w => 87,
      :x => 88,
      :y => 89,
      :z => 90,
      :divide => 257,
      :multiply => 258,
      :subtract => 259,
      :plus => 260,
      :f1 => 261,
      :f2 => 262,
      :f3 => 263,
      :f4 => 264,
      :f5 => 265,
      :f6 => 266,
      :f7 => 267,
      :f8 => 268,
      :f9 => 269,
      :f10 => 270,
      :f11 => 271,
      :f12 => 272,
      :home => 273,
      :end => 274,
      :insert => 275,
      :delete => 276,
      :page_up => 277,
      :page_down => 278,
      :backspace => 279,
      :tab => 280,
      :print_screen => 281,
      :pause => 282
    }.freeze
  end
end
