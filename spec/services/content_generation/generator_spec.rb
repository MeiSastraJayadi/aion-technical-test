require "rails_helper"

RSpec.describe ContentGeneration::Generator do
  subject(:generator) { described_class.new(request, provider: provider) }

  let(:request) { create(:content_generation_request, content_type: "lesson") }
  let(:provider) { instance_double(ContentGeneration::MockProvider, generate: valid_payload) }
  let(:valid_payload) do
    {
      "title" => "Introduction to Ruby",
      "content_type" => "lesson",
      "body" => "Generated educational content.",
      "learning_objectives" => [ "Understand Ruby basics" ]
    }
  end

  describe "#call" do
    it "creates a content item and completes the request" do
      result = generator.call

      expect(result).to be_a(ContentItem)
      expect(result).to be_persisted
      expect(result.title).to eq("Introduction to Ruby")
      expect(request.reload).to be_completed
      expect(request.content_item).to eq(result)
    end

    it "moves the request to processing before calling the provider" do
      observed_status = nil
      capturing_provider = instance_double(ContentGeneration::MockProvider)

      allow(capturing_provider).to receive(:generate) do |generation_request|
        observed_status = generation_request.status
        valid_payload
      end

      described_class.new(request, provider: capturing_provider).call

      expect(observed_status).to eq("processing")
    end

    it "raises InvalidOutputError and persists nothing when output is invalid" do
      allow(provider).to receive(:generate).and_return(
        valid_payload.merge("body" => "", "learning_objectives" => [])
      )

      expect { generator.call }.to raise_error(ContentGeneration::InvalidOutputError)
      expect(request.reload).to be_processing
      expect(ContentItem.count).to eq(0)
    end

    it "raises InvalidOutputError when the payload is not a hash" do
      allow(provider).to receive(:generate).and_return(nil)

      expect { generator.call }
        .to raise_error(ContentGeneration::InvalidOutputError, /non-hash/)
      expect(request.reload).to be_processing
      expect(ContentItem.count).to eq(0)
    end

    it "raises InvalidOutputError when content_type does not match the request" do
      allow(provider).to receive(:generate).and_return(
        valid_payload.merge("content_type" => "quiz")
      )

      expect { generator.call }.to raise_error(ContentGeneration::InvalidOutputError)
      expect(ContentItem.count).to eq(0)
    end

    it "accepts symbol keys from the provider" do
      allow(provider).to receive(:generate).and_return(valid_payload.symbolize_keys)

      expect { generator.call }.not_to raise_error
      expect(request.reload).to be_completed
    end

    it "propagates ProviderError" do
      allow(provider).to receive(:generate).and_raise(
        ContentGeneration::ProviderError,
        "provider unavailable"
      )

      expect { generator.call }
        .to raise_error(ContentGeneration::ProviderError, "provider unavailable")
      expect(ContentItem.count).to eq(0)
    end

    it "wraps unexpected provider errors as ProviderError" do
      allow(provider).to receive(:generate).and_raise(StandardError, "boom")

      expect { generator.call }
        .to raise_error(ContentGeneration::ProviderError, /boom/)
      expect(ContentItem.count).to eq(0)
    end

    it "returns the existing item when the request is already completed" do
      item = create(:content_item, content_generation_request: request)
      request.completed!

      expect(generator.call).to eq(item)
      expect(provider).not_to have_received(:generate)
    end

    it "raises Error when the request already failed" do
      request.failed!

      expect { generator.call }
        .to raise_error(ContentGeneration::Error, /failed/)
    end
  end
end
