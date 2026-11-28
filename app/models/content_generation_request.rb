class ContentGenerationRequest < ApplicationRecord
  include UuidPrimaryKey
  has_one :content_item, dependent: :destroy
end
