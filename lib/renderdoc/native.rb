# frozen_string_literal: true

require "ffi"

require_relative "errors"
require_relative "native/generated"

module RenderDoc
  module Native
    extend FFI::Library

    class APITable < FFI::Struct
      layout(*API_TABLE_FIELDS.flat_map { |field| [field, :pointer] })
    end

    class API
      def initialize(pointer, owner: nil)
        @table = APITable.new(pointer)
        @owner = owner
        @functions = {}
      end

      def call(name, *arguments)
        function(name).call(*arguments)
      end

      private

      def function(name)
        @functions[name] ||= begin
          return_type, argument_types = FUNCTION_SIGNATURES.fetch(name)
          pointer = @table[name]
          raise VersionError, "RenderDoc returned a null pointer for #{name}" if pointer.null?

          FFI::Function.new(return_type, argument_types, pointer)
        end
      end
    end

    class WindowsAPI
      KERNEL_LIBRARY = "kernel32.dll"

      def initialize(dynamic_library: FFI::DynamicLibrary)
        flags = FFI::DynamicLibrary::RTLD_NOW | FFI::DynamicLibrary::RTLD_LOCAL
        @kernel = dynamic_library.open(KERNEL_LIBRARY, flags)
        @get_module_handle = windows_function(:pointer, [:string], "GetModuleHandleA")
        @get_proc_address = windows_function(:pointer, %i[pointer string], "GetProcAddress")
      end

      def renderdoc_api_pointer
        handle = @get_module_handle.call("renderdoc.dll")
        return if handle.null?

        pointer = @get_proc_address.call(handle, "RENDERDOC_GetAPI")
        pointer unless pointer.null?
      end

      private

      def windows_function(return_type, argument_types, name)
        FFI::Function.new(return_type, argument_types, @kernel.find_function(name), convention: :stdcall)
      end
    end

    class Loader
      LINUX_LIBRARY = "librenderdoc.so"
      GET_API_SYMBOL = "RENDERDOC_GetAPI"

      def initialize(platform: RUBY_PLATFORM, dynamic_library: FFI::DynamicLibrary, windows_api: nil)
        @platform = platform
        @dynamic_library = dynamic_library
        @windows_api = windows_api
      end

      def load
        return if macos?

        function_pointer, owner = get_api_pointer
        return unless function_pointer

        request_api(function_pointer, owner)
      end

      private

      def get_api_pointer
        return [windows_api.renderdoc_api_pointer, windows_api] if windows?

        library = open_loaded_library(LINUX_LIBRARY)
        return [nil, nil] unless library

        [library.find_function(GET_API_SYMBOL), library]
      rescue FFI::NotFoundError
        [nil, nil]
      end

      def open_loaded_library(name)
        flags = FFI::DynamicLibrary::RTLD_NOW | FFI::DynamicLibrary::RTLD_NOLOAD
        @dynamic_library.open(name, flags)
      rescue LoadError
        nil
      end

      def request_api(function_pointer, owner)
        get_api = FFI::Function.new(:int, %i[int pointer], function_pointer)
        output = FFI::MemoryPointer.new(:pointer)
        result = get_api.call(API_VERSION, output)
        pointer = output.read_pointer

        if result.zero? || pointer.null?
          raise VersionError, "Loaded RenderDoc does not support the required in-application API 1.6.0"
        end

        API.new(pointer, owner: owner)
      end

      def windows_api
        @windows_api ||= WindowsAPI.new(dynamic_library: @dynamic_library)
      end

      def windows?
        @platform.match?(/mswin|mingw|cygwin/i)
      end

      def macos?
        @platform.include?("darwin")
      end
    end
  end
end
