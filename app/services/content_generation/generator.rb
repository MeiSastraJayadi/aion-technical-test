module ContentGeneration
  class Generator
    def initialize(request, provider: MockProvider.new)
      @request = request
      @provider = provider
    end


    def call
      return request.content_item if request.completed?

      fail Error, "Cannot generate content for a failed request" if request.failed?

      # Mark the request in flight before the provider call so status polling is accurate.
      request.processing! unless request.processing?

      content_item = build_content_item(generate_raw_payload)
      validate_content_item!(content_item)

      # Save the item and complete the request atomically.
      ContentGenerationRequest.transaction do
        content_item.save!
        request.completed!
      end

      content_item
    end

    private

    attr_reader :request, :provider

    def generate_raw_payload
      provider.generate(request)
    rescue Error
      raise
    rescue StandardError => e
      fail ProviderError, "Provider failed: #{e.message}"
    end

    def build_content_item(raw)
      fail InvalidOutputError, "Provider returned a non-hash payload" unless raw.is_a?(Hash)
      attributes = raw.transform_keys(&:to_s)
                       .slice("title", "content_type", "body", "learning_objectives")

      request.build_content_item(attributes)
    end

    def validate_content_item!(content_item)
      return if content_item.valid?

      fail InvalidOutputError, content_item.errors.full_messages.to_sentence
    end
  end
end
