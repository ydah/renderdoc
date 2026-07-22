# frozen_string_literal: true

require "tmpdir"

if ENV["RENDERDOC_INTEGRATION"] == "1"
  module RenderDocIntegrationSDL
    extend FFI::Library

    ffi_lib "SDL2"

    attach_function :SDL_Init, [:uint32], :int
    attach_function :SDL_Quit, [], :void
    attach_function :SDL_GL_SetAttribute, %i[int int], :int
    attach_function :SDL_CreateWindow, %i[string int int int int uint32], :pointer
    attach_function :SDL_DestroyWindow, [:pointer], :void
    attach_function :SDL_GL_CreateContext, [:pointer], :pointer
    attach_function :SDL_GL_DeleteContext, [:pointer], :void
    attach_function :SDL_GL_SwapWindow, [:pointer], :void
    attach_function :SDL_GetError, [], :string

    INIT_VIDEO = 0x20
    WINDOW_OPENGL = 0x2
    WINDOW_HIDDEN = 0x8
    WINDOW_POSITION_UNDEFINED = 0x1FFF0000
    GL_CONTEXT_MAJOR_VERSION = 17
    GL_CONTEXT_MINOR_VERSION = 18
    GL_CONTEXT_PROFILE_MASK = 21
    GL_CONTEXT_PROFILE_CORE = 1

    module OpenGL
      extend FFI::Library

      ffi_lib "GL"

      attach_function :glClearColor, %i[float float float float], :void
      attach_function :glClear, [:uint32], :void
      attach_function :glFinish, [], :void

      COLOR_BUFFER_BIT = 0x4000
    end

    module_function

    def with_context
      raise "SDL initialization failed: #{SDL_GetError()}" unless SDL_Init(INIT_VIDEO).zero?

      configure_context
      window = SDL_CreateWindow(
        "renderdoc-ruby integration", WINDOW_POSITION_UNDEFINED, WINDOW_POSITION_UNDEFINED,
        64, 64, WINDOW_OPENGL | WINDOW_HIDDEN
      )
      raise "SDL window creation failed: #{SDL_GetError()}" if window.null?

      context = SDL_GL_CreateContext(window)
      raise "OpenGL context creation failed: #{SDL_GetError()}" if context.null?

      yield window
    ensure
      SDL_GL_DeleteContext(context) if defined?(context) && context && !context.null?
      SDL_DestroyWindow(window) if defined?(window) && window && !window.null?
      SDL_Quit()
    end

    def configure_context
      SDL_GL_SetAttribute(GL_CONTEXT_MAJOR_VERSION, 3)
      SDL_GL_SetAttribute(GL_CONTEXT_MINOR_VERSION, 3)
      SDL_GL_SetAttribute(GL_CONTEXT_PROFILE_MASK, GL_CONTEXT_PROFILE_CORE)
    end

    def render_frame(window)
      OpenGL.glClearColor(0.1, 0.3, 0.8, 1.0)
      OpenGL.glClear(OpenGL::COLOR_BUFFER_BIT)
      OpenGL.glFinish
      SDL_GL_SwapWindow(window)
    end
  end
end

RSpec.describe "RenderDoc in-application API", :renderdoc do
  it "writes and enumerates a real software-rendered frame capture" do
    expect(RenderDoc).to be_available
    capture_count = RenderDoc.captures.length
    RenderDoc.capture_path_template = File.join(Dir.tmpdir, "renderdoc-ruby-#{Process.pid}")

    RenderDocIntegrationSDL.with_context do |window|
      RenderDoc.capture { RenderDocIntegrationSDL.render_frame(window) }
    end

    capture = RenderDoc.captures.fetch(capture_count)
    expect(File).to exist(capture.path)
    expect(File.extname(capture.path)).to eq(".rdc")
  end
end
