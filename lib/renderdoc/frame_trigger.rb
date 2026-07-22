# frozen_string_literal: true

module RenderDoc
  class FrameTrigger
    ENVIRONMENT_VARIABLE = "STAGECRAFT_RENDERDOC"
    FRAME_PATTERN = /\Aframe:(\d+)\z/

    attr_reader :frame

    def self.from_environment(environment: ENV, renderdoc: RenderDoc)
      specification = environment[ENVIRONMENT_VARIABLE]
      return unless specification

      match = FRAME_PATTERN.match(specification)
      unless match
        raise ArgumentError, "#{ENVIRONMENT_VARIABLE} must use the form frame:N"
      end

      new(frame: Integer(match[1], 10), renderdoc: renderdoc)
    end

    def initialize(frame:, renderdoc: RenderDoc)
      raise ArgumentError, "frame must be a non-negative Integer" unless frame.is_a?(Integer) && frame >= 0

      @frame = frame
      @renderdoc = renderdoc
      @triggered = false
    end

    def call(current_frame)
      return false if @triggered || current_frame != frame

      @renderdoc.trigger_capture
      @triggered = true
      true
    end

    alias tick call
  end
end
