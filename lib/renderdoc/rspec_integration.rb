# frozen_string_literal: true

module RenderDoc
  module RSpecIntegration
    class FailureCapture
      def initialize(renderdoc: RenderDoc)
        @renderdoc = renderdoc
      end

      def capture(example)
        return unless example.exception
        return unless @renderdoc.available?

        captures_before = @renderdoc.captures.length
        rerun_example_in_capture(example)
        report_capture(example, captures_before)
      rescue RenderDoc::Error => error
        example.reporter.message("RenderDoc capture failed: #{error.message}")
      end

      private

      def rerun_example_in_capture(example)
        block = example.instance_variable_get(:@example_block)
        raise RenderDoc::CaptureError, "RSpec example block is unavailable" unless block

        @renderdoc.capture(title: example.full_description) do
          rerun_example_block(example, block)
        end
      end

      def rerun_example_block(example, block)
        example.example_group_instance.instance_exec(example, &block)
      rescue Exception => error # rubocop:disable Lint/RescueException -- RSpec failures inherit directly from Exception
        raise if error.is_a?(SystemExit) || error.is_a?(SignalException) || error.is_a?(NoMemoryError)

        nil
      end

      def report_capture(example, captures_before)
        captures = @renderdoc.captures
        capture = captures.drop(captures_before).last || captures.last
        message = capture ? "RenderDoc capture: #{capture.path}" : "RenderDoc capture completed"
        example.reporter.message(message)
      end
    end

    class << self
      def install!(configuration = ::RSpec.configuration)
        @installed_configurations ||= {}
        return if @installed_configurations[configuration.object_id]

        configuration.append_after(:each, :renderdoc_on_failure) do |example|
          FailureCapture.new.capture(example)
        end
        @installed_configurations[configuration.object_id] = true
      end
    end
  end
end
