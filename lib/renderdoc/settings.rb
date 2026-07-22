# frozen_string_literal: true

module RenderDoc
  module Settings
    def overlay
      with_api(default: false) { |api| (api.call(:GetOverlayBits) & 1) == 1 }
    end

    def overlay=(enabled)
      with_api(default: false) do |api|
        api.call(:MaskOverlayBits, 0, enabled ? 0xF : 0)
        true
      end
    end

    def capture_keys=(keys)
      set_keys(:SetCaptureKeys, keys)
    end

    def focus_toggle_keys=(keys)
      set_keys(:SetFocusToggleKeys, keys)
    end

    def option(name, value)
      option_id = enum_value(Native::CAPTURE_OPTIONS, name, "capture option")
      function, native_value = option_argument(value)
      with_api(default: false) { |api| !api.call(function, option_id, native_value).zero? }
    end

    def option_value(name, type: :uint32)
      option_id = enum_value(Native::CAPTURE_OPTIONS, name, "capture option")
      function = {uint32: :GetCaptureOptionU32, float: :GetCaptureOptionF32}.fetch(type) do
        raise ArgumentError, "type must be :uint32 or :float"
      end
      with_api { |api| api.call(function, option_id) }
    end

    private

    def set_keys(function, keys)
      values = Array(keys).map { |key| enum_value(Native::INPUT_BUTTONS, key, "input button") }
      pointer = values.empty? ? NULL_POINTER : FFI::MemoryPointer.new(:int, values.length)
      pointer.write_array_of_int(values) unless values.empty?
      with_api(default: false) { |api| api.call(function, pointer, values.length); true }
    end

    def enum_value(mapping, name, kind)
      mapping.fetch(name.to_s.downcase.to_sym)
    rescue KeyError
      raise ArgumentError, "unknown RenderDoc #{kind}: #{name.inspect}"
    end

    def option_argument(value)
      return [:SetCaptureOptionF32, value] if value.is_a?(Float)
      return [:SetCaptureOptionU32, value ? 1 : 0] if value == true || value == false
      return [:SetCaptureOptionU32, value] if value.is_a?(Integer) && value.between?(0, UINT32_MAX)

      raise ArgumentError, "option value must be a boolean, Float, or unsigned 32-bit Integer"
    end
  end
end
