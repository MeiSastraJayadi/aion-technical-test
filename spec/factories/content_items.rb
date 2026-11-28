FactoryBot.define do
  factory :content_item do
    content_generation_request { nil }
    title { "MyString" }
    content_type { "MyString" }
    body { "MyText" }
    learning_objectives { "" }
  end
end
