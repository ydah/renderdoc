# frozen_string_literal: true

require "renderdoc/rspec_integration"

RSpec.describe RenderDoc::RSpecIntegration do
  describe RenderDoc::RSpecIntegration::FailureCapture do
    subject(:failure_capture) { described_class.new(renderdoc: renderdoc) }

    let(:renderdoc) { class_spy(RenderDoc) }
    let(:reporter) { instance_spy(RSpec::Core::Reporter) }
    let(:group_instance) { Object.new }
    let(:example) do
      instance_double(
        RSpec::Core::Example,
        exception: RuntimeError.new("comparison failed"),
        reporter: reporter,
        example_group_instance: group_instance,
        full_description: "renders the bloom pass"
      ).tap { |value| value.instance_variable_set(:@example_block, example_block) }
    end
    let(:example_block) do
      proc do
        @render_count = (@render_count || 0) + 1
        raise RSpec::Expectations::ExpectationNotMetError, "still different"
      end
    end

    it "reruns a failed example inside a capture and reports the path" do
      capture = RenderDoc::Capture.new(path: "/tmp/bloom.rdc", timestamp: Time.now.utc)
      allow(renderdoc).to receive(:available?).and_return(true)
      allow(renderdoc).to receive(:captures).and_return([], [capture])
      allow(renderdoc).to receive(:capture).and_yield

      expect { failure_capture.capture(example) }.not_to raise_error

      expect(renderdoc).to have_received(:capture).with(title: "renders the bloom pass")
      expect(group_instance.instance_variable_get(:@render_count)).to eq(1)
      expect(reporter).to have_received(:message).with("RenderDoc capture: /tmp/bloom.rdc")
    end

    it "does nothing when RenderDoc is unavailable" do
      allow(renderdoc).to receive(:available?).and_return(false)

      failure_capture.capture(example)

      expect(renderdoc).not_to have_received(:capture)
      expect(reporter).not_to have_received(:message)
    end

    it "reports capture errors without replacing the original example failure" do
      allow(renderdoc).to receive(:available?).and_return(true)
      allow(renderdoc).to receive(:captures).and_return([])
      allow(renderdoc).to receive(:capture).and_raise(RenderDoc::CaptureError, "capture failed")

      expect { failure_capture.capture(example) }.not_to raise_error
      expect(reporter).to have_received(:message).with("RenderDoc capture failed: capture failed")
    end
  end

  describe ".install!" do
    it "registers only one metadata-scoped after hook per RSpec configuration" do
      configuration = instance_spy(RSpec::Core::Configuration)

      described_class.install!(configuration)
      described_class.install!(configuration)

      expect(configuration).to have_received(:append_after).with(:each, :renderdoc_on_failure).once
    end
  end
end
