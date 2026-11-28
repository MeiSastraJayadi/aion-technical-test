require 'rails_helper'

RSpec.describe ContentGenerationRequest, type: :model do
  describe "validations" do
    it "is valid with valid attributes" do
      expect(build(:content_generation_request)).to be_valid
    end

    it "requires a title" do
      request = build(:content_generation_request, title: nil)

      expect(request).not_to be_valid
      expect(request.errors[:title]).to include("can't be blank")
    end

    it "requires a description" do
      request = build(:content_generation_request, description: nil)

      expect(request).not_to be_valid
      expect(request.errors[:description]).to include("can't be blank")
    end

    it "requires a content type" do
      request = build(:content_generation_request, content_type: nil)

      expect(request).not_to be_valid
      expect(request.errors[:content_type]).to include("can't be blank")
    end

    it "rejects unsupported content types" do
      request = build(:content_generation_request, content_type: "video")

      expect(request).not_to be_valid
      expect(request.errors[:content_type]).to include("is not included in the list")
    end

    it "limits the title length" do
      request = build(:content_generation_request, title: "a" * 201)

      expect(request).not_to be_valid
      expect(request.errors[:title]).to include("is too long (maximum is 200 characters)")
    end

    it "limits the description length" do
      request = build(:content_generation_request, description: "a" * 5_001)

      expect(request).not_to be_valid
      expect(request.errors[:description]).to include("is too long (maximum is 5000 characters)")
    end
  end

  describe "status" do
    it "defaults to pending" do
      expect(build(:content_generation_request).status).to eq("pending")
    end
  end

  describe "normalization" do
    it "strips and downcases attributes before validation" do
      request = build(
        :content_generation_request,
        title: "  Introduction  ",
        description: "  Basic Ruby  ",
        content_type: " LESSON "
      )

      request.valid?

      expect(request.title).to eq("Introduction")
      expect(request.description).to eq("Basic Ruby")
      expect(request.content_type).to eq("lesson")
    end
  end

  describe ".deduplication_key_for" do
    it "is stable across casing and surrounding whitespace" do
      first = described_class.deduplication_key_for(
        title: " Introduction ",
        description: " Basic Ruby ",
        content_type: "LESSON"
      )
      second = described_class.deduplication_key_for(
        title: "introduction",
        description: "basic ruby",
        content_type: "lesson"
      )

      expect(first).to eq(second)
    end

    it "changes when the input changes" do
      first = described_class.deduplication_key_for(
        title: "Introduction",
        description: "Basic Ruby",
        content_type: "lesson"
      )
      second = described_class.deduplication_key_for(
        title: "Advanced Ruby",
        description: "Basic Ruby",
        content_type: "lesson"
      )

      expect(first).not_to eq(second)
    end
  end

  describe "deduplication key assignment" do
    it "assigns the key before validation" do
      request = build(
        :content_generation_request,
        title: "Introduction",
        description: "Basic Ruby",
        content_type: "lesson"
      )

      request.valid?

      expect(request.deduplication_key).to eq(
        described_class.deduplication_key_for(
          title: "Introduction",
          description: "Basic Ruby",
          content_type: "lesson"
        )
      )
    end
  end

  describe "database constraints" do
    it "prevents a duplicate active request" do
      create(
        :content_generation_request,
        title: "Introduction",
        description: "Basic Ruby",
        content_type: "lesson"
      )

      duplicate = build(
        :content_generation_request,
        title: " introduction ",
        description: " basic ruby ",
        content_type: "LESSON"
      )

      expect { duplicate.save! }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "allows a new request when the previous one failed" do
      create(
        :content_generation_request,
        title: "Introduction",
        description: "Basic Ruby",
        content_type: "lesson",
        status: :failed
      )

      duplicate = build(
        :content_generation_request,
        title: "Introduction",
        description: "Basic Ruby",
        content_type: "lesson"
      )

      expect { duplicate.save! }.not_to raise_error
    end
  end

  describe "scopes" do
    it "excludes failed requests from not_failed" do
      pending_request = create(:content_generation_request)
      create(:content_generation_request, status: :failed)

      expect(described_class.not_failed).to contain_exactly(pending_request)
    end
  end

  describe "associations" do
    it "destroys its content item when destroyed" do
      request = create(:content_generation_request)
      create(:content_item, content_generation_request: request)

      expect { request.destroy }.to change(ContentItem, :count).by(-1)
    end
  end
end
