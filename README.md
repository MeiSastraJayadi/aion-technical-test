# Content Generation API

Rails 8.1 API-only application for creating content generation requests and producing educational content items in the background.

The content generation module is implemented as a self-contained Rails API so it can be run and reviewed independently. It covers request validation, mocked generation, persistence, status tracking, duplicate prevention, and tests..

## Requirements

- Ruby 3.4.13
- Rails 8.1.4.1
- SQLite 3

## Setup

```bash
bundle install
bin/rails db:prepare
bin/rails server
```

The API listens on `http://localhost:3000`.

Development uses the Active Job async adapter, so jobs run inside the Rails process. No separate worker is required.

## Tests

```bash
bin/rails db:test:prepare
bundle exec rspec
```

Additional checks:

```bash
bin/rubocop
bin/brakeman --no-pager
bin/rails zeitwerk:check
```

GitHub Actions runs Brakeman, bundler-audit, RuboCop, and RSpec.

## API

### Create a request

```http
POST /api/v1/generation-requests
Content-Type: application/json
```

```json
{
  "title": "Introduction to Ruby",
  "description": "Basic Ruby for beginners",
  "content_type": "lesson"
}
```

Fields:

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `title` | string | yes | Maximum 200 characters |
| `description` | string | yes | Maximum 5000 characters |
| `content_type` | string | yes | `lesson`, `article`, `quiz`, `exercise`, `summary` |

The endpoint accepts a flat JSON object. `content_type` is case-insensitive and stored in lowercase.

Response `202 Accepted`:

```json
{
  "data": {
    "id": "0f8fad5b-d9cb-469f-a165-70867728950e",
    "status": "pending",
    "title": "Introduction to Ruby",
    "content_type": "lesson",
    "error_message": null,
    "content_item": null,
    "status_url": "/api/v1/generation-requests/0f8fad5b-d9cb-469f-a165-70867728950e"
  }
}
```

The response includes a `Location` header. Generation runs asynchronously, so poll the status endpoint until the request reaches `completed` or `failed`.

### Get request status

```http
GET /api/v1/generation-requests/:id
```

Completed response:

```json
{
  "data": {
    "id": "0f8fad5b-d9cb-469f-a165-70867728950e",
    "status": "completed",
    "title": "Introduction to Ruby",
    "content_type": "lesson",
    "error_message": null,
    "content_item": {
      "id": "f4b1c6a2-3d5e-4f7a-8b9c-1d2e3f4a5b6c",
      "title": "Introduction to Ruby",
      "content_type": "lesson",
      "body": "Generated educational content...",
      "learning_objectives": [
        "Understand the basics of Ruby",
        "Apply the concepts in practice"
      ]
    },
    "status_url": "/api/v1/generation-requests/0f8fad5b-d9cb-469f-a165-70867728950e"
  }
}
```

Failed response:

```json
{
  "data": {
    "id": "0f8fad5b-d9cb-469f-a165-70867728950e",
    "status": "failed",
    "title": "Introduction to Ruby",
    "content_type": "lesson",
    "error_message": "Body can't be blank, Learning objectives must be a non-empty array of strings",
    "content_item": null,
    "status_url": "/api/v1/generation-requests/0f8fad5b-d9cb-469f-a165-70867728950e"
  }
}
```

Status values:

| Status | Meaning |
| --- | --- |
| `pending` | Request accepted, job not started |
| `processing` | Job is running |
| `completed` | Content item saved |
| `failed` | Generation failed, `error_message` is set |

### Error responses

Invalid input, `422 Unprocessable Content`:

```json
{
  "error": {
    "code": "validation_error",
    "message": "Validation failed",
    "details": {
      "content_type": ["is not included in the list"]
    }
  }
}
```

Duplicate active request, `409 Conflict`:

```json
{
  "error": {
    "code": "duplicate_request",
    "message": "A content generation request with the same input already exists",
    "request_id": "0f8fad5b-d9cb-469f-a165-70867728950e",
    "status_url": "/api/v1/generation-requests/0f8fad5b-d9cb-469f-a165-70867728950e"
  }
}
```

Unknown request, `404 Not Found`:

```json
{
  "error": {
    "code": "not_found",
    "message": "Resource not found"
  }
}
```

## Background processing

`ContentGenerationJob` runs the generation service and records the result on the request.

```text
pending -> processing -> completed
                      -> failed
```

Invalid generated content marks the request as failed and is not saved.

Provider errors are retried with polynomial backoff. The job stops after 3 attempts and marks the request as failed.

Adapter configuration:

| Environment | Adapter |
| --- | --- |
| Development | `:async` |
| Test | `:test` |
| Production | Solid Queue |

In production, start a worker with `bin/jobs` or run the Solid Queue supervisor inside Puma with `SOLID_QUEUE_IN_PUMA=1`.

## Duplicate prevention

Each request stores a SHA256 fingerprint of the normalized `title`, `description`, and `content_type`.

A partial unique index enforces uniqueness for requests in `pending`, `processing`, or `completed` state. A duplicate active request returns `409`.

Requests that failed can be submitted again.

The database index handles concurrent submissions.

## Mock provider

`ContentGeneration::MockProvider` is used for local development and tests.

A title starting with `[invalid]` returns malformed content and causes a failed request.

A title starting with `[fail]` raises a provider error and triggers job retries.

To integrate a real AI service, replace `MockProvider` with a client that responds to `generate(request)` and returns a hash with string keys: `title`, `content_type`, `body`, and `learning_objectives`.

## Architecture

```text
app/models/content_generation_request.rb
app/models/content_item.rb
app/services/content_generation/generator.rb
app/services/content_generation/mock_provider.rb
app/jobs/content_generation_job.rb
app/controllers/api/v1/content_generation_requests_controller.rb
app/serializers/content_generation_request_serializer.rb
```

Request flow:

```text
POST /api/v1/generation-requests
  -> ContentGenerationRequest record
  -> ContentGenerationJob
  -> ContentGeneration::Generator
  -> ContentGeneration::MockProvider
  -> ContentItem

GET /api/v1/generation-requests/:id
  -> ContentGenerationRequestSerializer
  -> JSON response
```

## Database

SQLite is used for development and test so the project runs without extra services. The schema uses string UUID primary keys, `json` for learning objectives, and indexes that PostgreSQL also supports.

The migrations can run on PostgreSQL after adding the `pg` gem and updating `config/database.yml`. No application code uses SQLite-specific SQL.


## Design decisions

- The API is asynchronous. `POST` returns `202` and clients poll the status endpoint. Generation failures can be retried without blocking the request.
- Requests and content items use UUID strings as primary keys. The SQLite adapter does not provide a native UUID type, so IDs are generated in Ruby and stored as `string(36)`.
- A request has at most one content item, enforced by a unique index.
- Generated content is validated before it is saved. If the output is invalid, the request is marked failed and no content item is created.
- Duplicate detection is based on normalized input. This blocks repeated active submissions with the same title, description, and content type.
- Failed requests can be retried by submitting the same input again. There is no separate retry endpoint.
- SQLite is used for development and test to keep setup self-contained. The schema is portable to PostgreSQL.

## Assumptions

- No existing application was provided, so the content generation module is delivered as a standalone Rails API.
- The supported content types are `lesson`, `article`, `quiz`, `exercise`, and `summary`. The list can be extended in `ContentGenerationRequest::SUPPORTED_CONTENT_TYPES`.
- A duplicate is defined by the same normalized title, description, and content type while the existing request is pending, processing, or completed.
- Generation is mocked. `ContentGeneration::MockProvider` is a placeholder for a real AI client.
- The `[invalid]` and `[fail]` title prefixes are test triggers and are not part of the public API contract.
- The API has no list, update, or delete endpoints because the assessment only requires create and status.
- `learning_objectives` must contain at least one non-empty string. There is no maximum count.
- IDs are UUID v4 strings generated in the application.
- Authentication, authorization, CORS, and multi-tenancy are out of scope.
- The assessment does not require a specific database. SQLite is used for local development and test.

## Rate limiting

`POST /api/v1/generation-requests` is limited to 10 requests per minute per IP address.

Requests over the limit return `429 Too Many Requests` with a `Retry-After` header:

```json
{
  "error": {
    "code": "rate_limited",
    "message": "Too many requests. Try again later."
  }
}
```
Status polling through GET /api/v1/generation-requests/:id is not rate limited.
The limit is keyed by request.remote_ip. If the application runs behind a proxy, configure trusted proxies so the client IP is used.

## Manual check

Start the server:

```bash
bin/rails server
```

Create a request:

```bash
curl -i -X POST http://localhost:3000/api/v1/generation-requests \
  -H "Content-Type: application/json" \
  -d '{"title":"Introduction to Ruby","description":"Basic Ruby for beginners","content_type":"lesson"}'
```

Read the `id` from the response and fetch the status:

```bash
curl http://localhost:3000/api/v1/generation-requests/<id>
```

Trigger a validation failure in the generated content:

```bash
curl -X POST http://localhost:3000/api/v1/generation-requests \
  -H "Content-Type: application/json" \
  -d '{"title":"[invalid] Broken","description":"Demo failure","content_type":"lesson"}'
```

To test duplicate prevention, send the same request twice. The second request returns `409` while the first request is pending, processing, or completed.
