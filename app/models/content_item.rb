class ContentItem < ApplicationRecord
  include UuidPrimaryKey

  belongs_to :content_generation_request

  validates :title, presence: true
  validates :content_type, presence: true,
                           inclusion: { in: ContentGenerationRequest::SUPPORTED_CONTENT_TYPES }
  validates :body, presence: true

  validate :learning_objectives_must_be_a_non_empty_array_of_strings
  validate :content_type_must_match_request

  private

  def learning_objectives_must_be_a_non_empty_array_of_strings
    valid = learning_objectives.is_a?(Array) &&
      learning_objectives.any? &&
      learning_objectives.all? { |objective| objective.is_a?(String) && objective.present? }

    errors.add(:learning_objectives, "must be a non-empty array of strings") unless valid
  end

  def content_type_must_match_request
    return if content_type.blank? || content_generation_request.nil?
    return if content_type == content_generation_request.content_type

    errors.add(:content_type, "must match the content generation request")
  end
end
