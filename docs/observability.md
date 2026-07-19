# Observability

Per `PROJECT_PROFILE.md`, the observability need for this project is
**"basic structured logging only."** Tracing and metrics are
intentionally **not** set up -- this doc covers logging only, and
explains how to layer tracing/metrics in later if the need ever
changes.

## What's set up

Structured logging using Python's **standard library `logging`
module** with a custom JSON formatter (no third-party logging
dependency required -- idiomatic and dependency-free for a Python
stack).

| File | Purpose |
|---|---|
| `app/core/logging_config.py` | `setup_logging()` -- configures the root logger. Emits JSON in production/staging, human-readable text in local dev. Includes a `JSONFormatter` and a `HumanFormatter`. |
| `app/middleware/request_context.py` | A `contextvars.ContextVar` holding the current request's correlation id (`request_id`), so any log line emitted anywhere during request handling can be tagged with it. |
| `app/middleware/request_logging.py` | `RequestLoggingMiddleware` (Starlette/FastAPI `BaseHTTPMiddleware`) -- generates/propagates an `X-Request-ID` header and logs one structured `request_completed` (or `request_failed`) event per request, with method, path, status code, and duration in ms. |
| `app/main.py` | Wires it all up: calls `setup_logging()` at import time and registers `RequestLoggingMiddleware` on the FastAPI `app`. |

### Output format

- **Local dev** (`ENV` unset or not `production`/`staging`): plain text, e.g.
  `14:32:01 | INFO     | testproject.request | request_completed (request_id=...)`
- **Production/staging** (`ENV=production` or `ENV=staging`): one JSON object per line on stdout, e.g.
  ```json
  {"timestamp": "2026-07-19T18:32:01.123456+00:00", "level": "INFO", "logger": "testproject.request", "message": "request_completed", "request_id": "b3b4...", "path": "/health", "method": "GET", "status_code": 200, "duration_ms": 1.42}
  ```

Logs are written to **stdout**, which is the convention for
containerized apps (this project's deployment target is a Docker
container) -- the container runtime/log driver is responsible for
shipping stdout to wherever it needs to go (CloudWatch, Loki, etc.);
this scaffold does not assume or configure a specific destination.

### How to log in application code

```python
import logging

logger = logging.getLogger(__name__)

logger.info("order_created", extra={"order_id": order.id, "amount": order.amount})
logger.warning("payment_retry", extra={"order_id": order.id, "attempt": attempt})

try:
    ...
except Exception:
    logger.exception("order_processing_failed", extra={"order_id": order.id})
```

Anything passed via `extra={...}` is merged directly into the JSON
payload as additional structured fields (in human/dev mode it's
simply not shown inline, to keep local logs readable -- switch
`ENV=production` locally if you need to see the full JSON).

## Required env vars

| Var | Required? | Default | Purpose |
|---|---|---|---|
| `ENV` | No | `development` | `production` or `staging` switches log output to JSON; anything else uses the human-readable dev format. |
| `LOG_LEVEL` | No | `INFO` | Standard Python logging level name (`DEBUG`, `INFO`, `WARNING`, `ERROR`, `CRITICAL`). |

No API keys, DSNs, or vendor credentials are needed -- this setup has
zero external dependencies and ships nothing off-box.

## What was explicitly skipped

Per the project profile, **tracing and metrics were not set up**.
No OpenTelemetry SDK, no `/metrics` endpoint, and no vendor APM
(Datadog/Sentry/etc.) integration exists in this codebase.

## How to extend later

If observability needs grow, here's the natural upgrade path:

1. **Add tracing/metrics (vendor-neutral)**: add the
   `opentelemetry-sdk`, `opentelemetry-instrumentation-fastapi`, and
   an exporter package (e.g. `opentelemetry-exporter-otlp`) to your
   dependencies. Create `app/core/otel.py` with an SDK init function
   (TracerProvider + MeterProvider + exporter), call it before the
   `FastAPI()` app is constructed, and instrument the app with
   `FastAPIInstrumentor.instrument_app(app)`. Add a `/metrics`
   endpoint if you want Prometheus-style scraping alongside OTLP push.
2. **Add a specific vendor** (Datadog, Sentry, etc.): install that
   vendor's Python SDK (e.g. `ddtrace`, `sentry-sdk`), follow their
   FastAPI-specific init snippet, and add the required credential as
   an env var (e.g. `DD_API_KEY`, `SENTRY_DSN`) -- never hardcode it;
   read it from the environment and document it here.
3. In either case, keep the existing `request_id` correlation-id
   pattern -- most tracing SDKs let you attach it as a span attribute
   so logs and traces can be cross-referenced.
4. Update this file's "Required env vars" and "What's set up" tables
   to reflect the new state.
