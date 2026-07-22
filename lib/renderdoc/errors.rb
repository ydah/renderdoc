# frozen_string_literal: true

module RenderDoc
  class Error < StandardError; end

  class NotAttachedError < Error
    def initialize(message = nil)
      super(message || self.class.default_message)
    end

    def self.default_message
      return "RenderDoc does not support macOS. Use Xcode GPU Frame Capture for Metal applications." if RUBY_PLATFORM.include?("darwin")
      return "Launch the application from the RenderDoc UI so renderdoc.dll is already loaded." if Gem.win_platform?

      "Launch via the RenderDoc UI, or run with LD_PRELOAD=librenderdoc.so ruby app.rb."
    end
  end

  class VersionError < Error; end
  class CaptureError < Error; end
end
