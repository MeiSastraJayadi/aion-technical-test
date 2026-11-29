module UuidPrimaryKey
  extend ActiveSupport::Concern

  included do
    before_validation :assign_uuid_primary_key, on: :create
  end

  private
  # Generate IDs in Ruby because SQLite has no native UUID type.
  def assign_uuid_primary_key
    self.id ||= SecureRandom.uuid
  end
end
