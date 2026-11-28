require 'rails_helper'

RSpec.describe ContentItem, type: :model do
   describe "validations" do
    it "is valid with valid attributes" do
      expect(build(:content_item)).to be_valid
    end

    it "requires a title" do
      item = build(:content_item, title: nil)

      expect(item).not_to be_valid
      expect(item.errors[:title]).to include("can't be blank")
    end

    it "requires a body" do
      item = build(:content_item, body: nil)

      expect(item).not_to be_valid
      expect(item.errors[:body]).to include("can't be blank")
    end

    it "requires a content type" do
      item = build(:content_item, content_type: nil)

      expect(item).not_to be_valid
      expect(item.errors[:content_type]).to include("can't be blank")
    end

    it "rejects unsupported content types" do
      item = build(:content_item, content_type: "video")

      expect(item).not_to be_valid
      expect(item.errors[:content_type]).to include("is not included in the list")
    end

    it "requires content type to match the request" do
      request = build(:content_generation_request, content_type: "lesson")
      item = build(:content_item, content_generation_request: request)
      item.content_type = "quiz"

      expect(item).not_to be_valid
      expect(item.errors[:content_type]).to include("must match the content generation request")
    end

    it "requires a non-empty array of learning objectives" do
      item = build(:content_item, learning_objectives: [])

      expect(item).not_to be_valid
      expect(item.errors[:learning_objectives]).to include("must be a non-empty array of strings")
    end

    it "rejects blank learning objectives" do
      item = build(:content_item, learning_objectives: [ "Understand Ruby", "  " ])

      expect(item).not_to be_valid
      expect(item.errors[:learning_objectives]).to include("must be a non-empty array of strings")
    end

    it "rejects non-string learning objectives" do
      item = build(:content_item, learning_objectives: [ "Understand Ruby", 123 ])

      expect(item).not_to be_valid
      expect(item.errors[:learning_objectives]).to include("must be a non-empty array of strings")
    end

    it "rejects a non-array learning objectives value" do
      item = build(:content_item, learning_objectives: "Understand Ruby")

      expect(item).not_to be_valid
      expect(item.errors[:learning_objectives]).to include("must be a non-empty array of strings")
    end

    it "requires a content generation request" do
      item = build(
        :content_item,
        content_generation_request: nil,
        content_type: "lesson"
      )

      expect(item).not_to be_valid
      expect(item.errors[:content_generation_request]).to include("must exist")
    end
  end

  describe "database constraints" do
    it "allows only one content item per request" do
      request = create(:content_generation_request)
      create(:content_item, content_generation_request: request)
      duplicate = build(:content_item, content_generation_request: request)

      expect { duplicate.save! }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "associations" do
    it "belongs to a content generation request" do
      request = create(:content_generation_request)
      item = create(:content_item, content_generation_request: request)

      expect(item.content_generation_request).to eq(request)
    end
  end
end
