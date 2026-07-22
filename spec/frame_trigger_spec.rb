# frozen_string_literal: true

RSpec.describe RenderDoc::FrameTrigger do
  let(:renderdoc) { class_spy(RenderDoc) }

  describe ".from_environment" do
    it "creates a trigger from STAGECRAFT_RENDERDOC" do
      trigger = described_class.from_environment(
        environment: {"STAGECRAFT_RENDERDOC" => "frame:120"}, renderdoc: renderdoc
      )

      expect(trigger.frame).to eq(120)
    end

    it "returns nil when the environment variable is absent" do
      expect(described_class.from_environment(environment: {}, renderdoc: renderdoc)).to be_nil
    end

    it "rejects malformed values" do
      expect do
        described_class.from_environment(
          environment: {"STAGECRAFT_RENDERDOC" => "120"}, renderdoc: renderdoc
        )
      end.to raise_error(ArgumentError, /frame:N/)
    end
  end

  describe "#call" do
    it "triggers exactly once on the configured frame" do
      trigger = described_class.new(frame: 2, renderdoc: renderdoc)

      expect(trigger.call(1)).to be(false)
      expect(trigger.call(2)).to be(true)
      expect(trigger.call(2)).to be(false)
      expect(renderdoc).to have_received(:trigger_capture).once
    end
  end
end
