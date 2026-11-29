module Api
  module V1
    class ContentGenerationRequestsController < ApplicationController
      RATE_LIMIT_MAX = 10
      RATE_LIMIT_WINDOW = 1.minute

      # Limit expensive generation requests. Status polling remains unlimited.
      rate_limit to: RATE_LIMIT_MAX,
                 within: RATE_LIMIT_WINDOW,
                 only: :create,
                 with: :render_rate_limit_error

      def create
        request = ContentGenerationRequest.create!(content_generation_request_params)
        ContentGenerationJob.perform_later(request.id)

        render json: { data: ContentGenerationRequestSerializer.call(request) },
               status: :accepted,
               location: api_v1_content_generation_request_url(request)
      rescue ActiveRecord::RecordNotUnique
        # The partial unique index rejects active duplicates. Return 409 with the existing request.
        render_duplicate
      end

      def show
        request = ContentGenerationRequest.includes(:content_item).find(params[:id])

        render json: { data: ContentGenerationRequestSerializer.call(request) }
      end

      private

      def content_generation_request_params
        params.permit(:title, :description, :content_type)
      end

      def render_rate_limit_error
        response.headers["Retry-After"] = RATE_LIMIT_WINDOW.to_i.to_s

        render json: {
          error: {
            code: "rate_limited",
            message: "Too many requests. Try again later."
          }
        }, status: :too_many_requests
      end

      def render_duplicate
        key = ContentGenerationRequest.deduplication_key_for(
          title: params[:title],
          description: params[:description],
          content_type: params[:content_type]
        )
        existing = ContentGenerationRequest.not_failed.find_by(deduplication_key: key)

        render json: {
          error: {
            code: "duplicate_request",
            message: "A content generation request with the same input already exists",
            request_id: existing&.id,
            status_url: existing && api_v1_content_generation_request_path(existing)
          }
        }, status: :conflict
      end
    end
  end
end
