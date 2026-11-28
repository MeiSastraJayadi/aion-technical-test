class CreateContentItems < ActiveRecord::Migration[8.1]
  def change
    create_table :content_items, id: { type: :string, limit: 36 } do |t|
      t.references :content_generation_request,
        type: :string,
        limit: 36,
        null: false,
        foreign_key: true,
        index: { unique: true }
      t.string :title, null: false
      t.string :content_type, null: false
      t.text :body, null: false
      t.json :learning_objectives, null: false, default: []

      t.timestamps
    end
  end
end
