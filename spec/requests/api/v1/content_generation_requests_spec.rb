require "rails_helper"

RSpec.describe "Api::V1::ContentGenerationRequests", type: :request do
  let(:valid_params) do
    {
      title: "Introduction to Ruby",
      description: "Basic Ruby for beginners",
      content_type: "lesson"
    }
  end

  before do
    clear_enqueued_jobs
    clear_performed_jobs
  end

  describe "POST /api/v1/generation-requests" do
    it "accepts the request and enqueues generation" do
      expect {
        post api_v1_content_generation_requests_path, params: valid_params, as: :json
      }.to change(ContentGenerationRequest, :count).by(1)

      expect(ContentGenerationJob).to have_been_enqueued
      expect(response).to have_http_status(:accepted)
      expect(response.headers["Location"]).to be_present

      body = response.parsed_body
      expect(body.dig("data", "status")).to eq("pending")
      expect(body.dig("data", "id")).to be_present
      expect(body.dig("data", "status_url")).to be_present
    end

    it "generates the content item when the job runs" do
      perform_enqueued_jobs do
        post api_v1_content_generation_requests_path, params: valid_params, as: :json
      end

      request_id = response.parsed_body.dig("data", "id")
      request_record = ContentGenerationRequest.find(request_id)

      expect(request_record).to be_completed
      expect(request_record.content_item).to be_present

      get api_v1_content_generation_request_path(request_id)

      expect(response).to have_http_status(:ok)

      body = response.parsed_body
      expect(body.dig("data", "status")).to eq("completed")
      expect(body.dig("data", "content_item", "learning_objectives")).to be_an(Array)
    end

    it "returns 422 when required fields are missing" do
      post api_v1_content_generation_requests_path,
           params: { title: "" },
           as: :json

      expect(response).to have_http_status(422)

      body = response.parsed_body
      expect(body.dig("error", "code")).to eq("validation_error")
      expect(body.dig("error", "details", "title")).to be_present
      expect(body.dig("error", "details", "description")).to be_present
      expect(body.dig("error", "details", "content_type")).to be_present
    end

    it "returns 422 for an unsupported content type" do
      post api_v1_content_generation_requests_path,
           params: valid_params.merge(content_type: "video"),
           as: :json

      expect(response).to have_http_status(422)
      expect(response.parsed_body.dig("error", "details", "content_type")).to be_present
    end

    it "returns 409 for a duplicate active request" do
      post api_v1_content_generation_requests_path, params: valid_params, as: :json
      expect(response).to have_http_status(:accepted)

      expect {
        post api_v1_content_generation_requests_path,
             params: valid_params.merge(title: " introduction to ruby "),
             as: :json
      }.not_to change(ContentGenerationRequest, :count)

      expect(response).to have_http_status(:conflict)

      body = response.parsed_body
      expect(body.dig("error", "code")).to eq("duplicate_request")
    end

    it "allows resubmission after a failed request" do
      create(:content_generation_request, status: :failed, **valid_params)

      expect {
        post api_v1_content_generation_requests_path, params: valid_params, as: :json
      }.to change(ContentGenerationRequest, :count).by(1)

      expect(response).to have_http_status(:accepted)
    end

    it "reports generation failure through the status endpoint" do
      perform_enqueued_jobs do
        post api_v1_content_generation_requests_path,
             params: valid_params.merge(title: "[invalid] Introduction"),
             as: :json
      end

      request_id = response.parsed_body.dig("data", "id")
      request_record = ContentGenerationRequest.find(request_id)

      expect(request_record).to be_failed
      expect(request_record.content_item).to be_nil

      get api_v1_content_generation_request_path(request_id)

      body = response.parsed_body
      expect(body.dig("data", "status")).to eq("failed")
      expect(body.dig("data", "error_message")).to be_present
    end
  end

  describe "GET /api/v1/generation-requests/:id" do
    it "returns 404 for an unknown request" do
      get api_v1_content_generation_request_path(SecureRandom.uuid)

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body.dig("error", "code")).to eq("not_found")
    end
  end
end
