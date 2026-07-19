"""ASGI middleware that assigns a request id and logs each request.

This is plain structured logging (no tracing/metrics SDK involved):
it generates/propagates a correlation id via `X-Request-ID`, stores it
in a ContextVar so `logging_config.py`'s formatters can attach it to
every log line emitted during the request, and logs a single
"request_completed" (or "request_failed") structured event per
request with method, path, status code, and duration.
"""

from __future__ import annotations

import logging
import time
import uuid

from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request

from app.middleware.request_context import request_id_var

logger = logging.getLogger("testproject.request")


class RequestLoggingMiddleware(BaseHTTPMiddleware):
    async def dispatch(self, request: Request, call_next):
        request_id = request.headers.get("X-Request-ID", str(uuid.uuid4()))
        token = request_id_var.set(request_id)
        start = time.perf_counter()
        try:
            response = await call_next(request)
        except Exception:
            logger.exception(
                "request_failed",
                extra={"path": request.url.path, "method": request.method},
            )
            raise
        else:
            duration_ms = round((time.perf_counter() - start) * 1000, 2)
            logger.info(
                "request_completed",
                extra={
                    "path": request.url.path,
                    "method": request.method,
                    "status_code": response.status_code,
                    "duration_ms": duration_ms,
                },
            )
            response.headers["X-Request-ID"] = request_id
            return response
        finally:
            request_id_var.reset(token)
