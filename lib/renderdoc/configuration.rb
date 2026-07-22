# frozen_string_literal: true

module RenderDoc
  class Configuration
    UNAVAILABLE_BEHAVIORS = %i[raise noop].freeze

    attr_reader :unavailable_behavior

    def initialize
      @unavailable_behavior = :raise
    end

    def unavailable_behavior=(behavior)
      behavior = behavior.to_sym
      unless UNAVAILABLE_BEHAVIORS.include?(behavior)
        raise ArgumentError, "unavailable behavior must be :raise or :noop"
      end

      @unavailable_behavior = behavior
    end

    def noop_when_unavailable?
      unavailable_behavior == :noop
    end
  end
end
