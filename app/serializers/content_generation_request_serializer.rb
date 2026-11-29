class ContentGenerationRequestSerializer
  def self.call(request)
    new(request).as_json
  end

  def initialize(request)
    @request = request
  end

  def as_json
    item = @request.content_item

    {
      id: @request.id,
      status: @request.status,
      title: @request.title,
      content_type: @request.content_type,
      error_message: @request.error_message,
      content_item: item ? content_item_payload(item) : nil,
      status_url: status_url
    }
  end

  private

  def content_item_payload(item)
    {
      id: item.id,
      title: item.title,
      content_type: item.content_type,
      body: item.body,
      learning_objectives: item.learning_objectives
    }
  end

  # Use a path so the serializer does not require a request host.
  def status_url
    Rails.application.routes.url_helpers
         .api_v1_content_generation_request_path(@request)
  end
end
