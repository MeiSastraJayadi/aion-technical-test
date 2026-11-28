FactoryBot.define do
  factory :content_generation_request do
    title { "MyString" }
    description { "MyText" }
    content_type { "MyString" }
    status { "MyString" }
    deduplication_key { "MyString" }
    error_message { "MyText" }
  end
end
