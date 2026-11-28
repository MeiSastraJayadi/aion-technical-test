FactoryBot.define do
  factory :content_generation_request do
    sequence(:title) { |n| "Content Title #{n}" }
    sequence(:description) { |n| "Content Description #{n}" }
    content_type { "lesson" }
  end
end
