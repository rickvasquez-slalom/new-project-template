"""Request-scoped context for structured logging.

Holds a per-request correlation id (`request_id`) in a `ContextVar` so
that any log statement emitted while handling a request -- regardless
of how deep in the call stack it happens -- can be automatically
tagged with the id that ties it back to that request.
"""

from __future__ import annotations

import contextvars

request_id_var: "contextvars.ContextVar[str | None]" = contextvars.ContextVar(
    "request_id", default=None
)
