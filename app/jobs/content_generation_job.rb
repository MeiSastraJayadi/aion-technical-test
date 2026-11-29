class ContentGenerationJob < ApplicationJob
  queue_as :default

  # After retries are exhausted, record the failure on the request.
  retry_on ContentGeneration::ProviderError,
        wait: :polynomially_longer,
        attempts: 3 do |job, error|
    request = ContentGenerationRequest.find_by(id: job.arguments.first)
    request&.update!(status: :failed, error_message: error.message)
  end

  discard_on ActiveRecord::RecordNotFound

  def perform(request_id)
    request = ContentGenerationRequest.find(request_id)
    return if request.completed? || request.failed?

    ContentGeneration::Generator.new(request).call
  rescue ContentGeneration::InvalidOutputError => e
    request.update!(status: :failed, error_message: e.message)
  rescue ActiveRecord::RecordInvalid => e
    request.update!(
      status: :failed,
      error_message: e.record.errors.full_messages.to_sentence
    )
  end
end
