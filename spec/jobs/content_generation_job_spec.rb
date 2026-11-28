require "rails_helper"

RSpec.describe ContentGenerationJob, type: :job do
  before do
    clear_enqueued_jobs
    clear_performed_jobs
  end

  describe "#perform" do
    it "generates content and completes the request" do
      request = create(:content_generation_request)

      described_class.perform_now(request.id)

      expect(request.reload).to be_completed
      expect(request.content_item).to be_present
    end

    it "marks the request failed when generated output is invalid" do
      request = create(:content_generation_request, title: "[invalid] Introduction")

      described_class.perform_now(request.id)

      expect(request.reload).to be_failed
      expect(request.error_message).to be_present
      expect(request.content_item).to be_nil
      expect(enqueued_jobs).to be_empty
    end

    it "skips completed requests" do
      request = create(:content_generation_request)
      create(:content_item, content_generation_request: request)
      request.completed!

      expect {
        described_class.perform_now(request.id)
      }.not_to change(ContentItem, :count)
    end

    it "skips failed requests" do
      request = create(:content_generation_request)
      request.failed!

      expect {
        described_class.perform_now(request.id)
      }.not_to change(ContentItem, :count)
    end

    it "discards missing requests" do
      expect {
        described_class.perform_now(SecureRandom.uuid)
      }.not_to raise_error
    end

    it "retries provider errors" do
      request = create(:content_generation_request, title: "[fail] Introduction")

      expect {
        described_class.perform_now(request.id)
      }.to have_enqueued_job(described_class).with(request.id)

      expect(request.reload).to be_processing
    end
  end
end
