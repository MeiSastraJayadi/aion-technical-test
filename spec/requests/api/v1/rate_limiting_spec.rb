require "rails_helper"

RSpec.describe "Rate limiting", type: :request do
  it "returns 429 after the create limit is exceeded" do
    10.times do
      post api_v1_content_generation_requests_path,
           params: { title: "" },
           as: :json

      expect(response).to have_http_status(422)
    end

    post api_v1_content_generation_requests_path,
         params: { title: "" },
         as: :json

    expect(response).to have_http_status(:too_many_requests)
    expect(response.headers["Retry-After"]).to eq("60")

    body = response.parsed_body
    expect(body.dig("error", "code")).to eq("rate_limited")
    expect(body.dig("error", "message")).to be_present
  end
end
