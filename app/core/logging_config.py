"""Structured logging configuration for testproject.

Uses Python's standard library ``logging`` module with a custom JSON
formatter -- no external dependency required. In production
(``ENV=production`` or ``ENV=staging``) logs are emitted as one JSON
object per line, suitable for ingestion by any log aggregator
(CloudWatch, Datadog, ELK, Loki, etc.). In local development, logs
are emitted in a plain, human-readable format.

Usage:
    from app.core.logging_config import setup_logging
    setup_logging()  # call once, at process startup

    import logging
    logger = logging.getLogger(__name__)
    logger.info("something happened", extra={"user_id": 123})
"""

from __future__ import annotations

import json
import logging
import os
import sys
from datetime import datetime, timezone
from typing import Any

from app.middleware.request_context import request_id_var

# Standard attributes present on every LogRecord. Anything else found on a
# record (i.e. passed via `extra={...}`) is treated as structured context
# and merged into the JSON payload.
_RESERVED_LOG_RECORD_ATTRS = {
    "name", "msg", "args", "levelname", "levelno", "pathname", "filename",
    "module", "exc_info", "exc_text", "stack_info", "lineno", "funcName",
    "created", "msecs", "relativeCreated", "thread", "threadName",
    "processName", "process", "message", "asctime",
}


class JSONFormatter(logging.Formatter):
    """Renders each LogRecord as a single-line JSON object."""

    def format(self, record: logging.LogRecord) -> str:
        payload: dict[str, Any] = {
            "timestamp": datetime.fromtimestamp(
                record.created, tz=timezone.utc
            ).isoformat(),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
        }

        request_id = request_id_var.get()
        if request_id:
            payload["request_id"] = request_id

        if record.exc_info:
            payload["exception"] = self.formatException(record.exc_info)

        for key, value in record.__dict__.items():
            if key in _RESERVED_LOG_RECORD_ATTRS or key.startswith("_"):
                continue
            payload.setdefault(key, value)

        return json.dumps(payload, default=str)


class HumanFormatter(logging.Formatter):
    """Human-readable formatter for local development."""

    def __init__(self) -> None:
        super().__init__(
            fmt="%(asctime)s | %(levelname)-8s | %(name)s | %(message)s",
            datefmt="%H:%M:%S",
        )

    def format(self, record: logging.LogRecord) -> str:
        base = super().format(record)
        request_id = request_id_var.get()
        if request_id:
            base += f" (request_id={request_id})"
        return base


def setup_logging() -> None:
    """Configure the root logger's handler/formatter based on env vars.

    Call this exactly once, as early as possible in process startup
    (see app/main.py).

    Env vars:
        ENV        "production" | "staging" | "development" (default: "development")
                   Controls JSON vs. human-readable output.
        LOG_LEVEL  Standard logging level name (default: "INFO").
    """
    env = os.getenv("ENV", "development").lower()
    level_name = os.getenv("LOG_LEVEL", "INFO").upper()
    level = getattr(logging, level_name, logging.INFO)

    handler = logging.StreamHandler(stream=sys.stdout)
    if env in ("production", "prod", "staging"):
        handler.setFormatter(JSONFormatter())
    else:
        handler.setFormatter(HumanFormatter())

    root = logging.getLogger()
    root.handlers.clear()
    root.addHandler(handler)
    root.setLevel(level)

    # Tame noisy third-party loggers by default.
    logging.getLogger("uvicorn.access").setLevel(logging.WARNING)
