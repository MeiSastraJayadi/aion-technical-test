class ContentItem < ApplicationRecord
  include UuidPrimaryKey
  belongs_to :content_generation_request
end
