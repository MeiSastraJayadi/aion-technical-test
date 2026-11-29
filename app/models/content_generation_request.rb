require "digest"

class ContentGenerationRequest < ApplicationRecord
  include UuidPrimaryKey

  SUPPORTED_CONTENT_TYPES = %w[lesson article quiz exercise summary].freeze

  has_one :content_item, dependent: :destroy

  enum :status, {
    pending: "pending",
    processing: "processing",
    completed: "completed",
    failed: "failed"
  }, default: :pending, validate: true

  before_validation :normalize_attribute, on: :create
  before_validation :assign_deduplication_key, on: :create

  validates :title, presence: true, length: { maximum: 200 }
  validates :description, presence: true, length: { maximum: 5_000 }
  validates :content_type, presence: true, inclusion: { in: SUPPORTED_CONTENT_TYPES }
  validates :deduplication_key, presence: true

  scope :not_failed, -> { where.not(status: :failed) }

  # Normalize input so casing and whitespace do not create different fingerprints.
  def self.deduplication_key_for(title:, description:, content_type:)
    normalized = [
      title.to_s.strip.downcase,
      description.to_s.strip.downcase,
      content_type.to_s.strip.downcase
    ]

    Digest::SHA256.hexdigest(normalized.join("\u0000"))
  end

  private

  def normalize_attribute
    self.title = self.title.to_s.strip
    self.description = self.description.to_s.strip
    self.content_type = self.content_type.to_s.strip.downcase
  end

  def assign_deduplication_key
    self.deduplication_key = self.class.deduplication_key_for(
      title: title,
      description: description,
      content_type: content_type
    )
  end
end
