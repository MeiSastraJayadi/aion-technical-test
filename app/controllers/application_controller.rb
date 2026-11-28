class ApplicationController < ActionController::API
  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
  rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable

  private

  def render_not_found
    render json: {
      error: {
        code: "not_found",
        message: "Resource not found"
      }
    }, status: :not_found
  end

  def render_unprocessable(exception)
    render json: {
      error: {
        code: "validation_error",
        message: "Validation failed",
        details: exception.record.errors.to_hash
      }
    }, status: :unprocessable_content
  end
end
