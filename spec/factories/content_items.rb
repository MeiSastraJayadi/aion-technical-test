FactoryBot.define do
  factory :content_item do
    association :content_generation_request

    title { "Generated Content" }
    content_type { content_generation_request.content_type }
    body { "Generated educational content..." }
    learning_objectives { [ "Understand the basics" ] }
  end
end
