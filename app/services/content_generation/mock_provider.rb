module ContentGeneration
  class MockProvider
    # Test-only triggers for failure scenarios. These prefixes are not part of the public API.
    FAILURE_PREFIX = "[fail]"
    INVALID_PREFIX = "[invalid]"

    def generate(request)
      raise ProviderError, "Simulated provider failure" if request.title.start_with?(FAILURE_PREFIX)

      return invalid_payload(request) if request.title.start_with?(INVALID_PREFIX)

      {
       "title": request.title,
        "content_type": request.content_type,
        "body": "Generated education content about #{request.description}",
        "learning_objectives": [
          "Understand the fundamentals of #{request.title}",
          "Apply the concepts in practice"
        ]
      }
    end

    private

    def invalid_payload(request)
      {
        "title": request.title,
        "content_type": request.content_type,
        "body": "",
        "learning_objectives": []
      }
    end
  end
end
