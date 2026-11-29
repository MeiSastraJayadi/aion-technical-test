class CreateContentGenerationRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :content_generation_requests, id: { type: :string, limit: 36 } do |t|
      t.string :title, null: false, limit: 200
      t.text :description, null: false
      t.string :content_type, null: false
      t.string :status, null: false, default: "pending"
      t.string :deduplication_key, null: false
      t.text :error_message

      t.timestamps
    end

    add_index :content_generation_requests, :status
    # Only active and completed requests block duplicates. Failed requests can be retried.
    add_index :content_generation_requests, :deduplication_key,
              unique: true,
              where: "status IN ('pending', 'processing', 'completed')"
  end
end
