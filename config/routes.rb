Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resources :content_generation_requests,
                only: %i[create show],
                path: "generation-requests"
    end
  end
end
