"""FastAPI application entrypoint for testproject."""

import logging

from fastapi import FastAPI

from app.core.logging_config import setup_logging
from app.middleware.request_logging import RequestLoggingMiddleware

setup_logging()
logger = logging.getLogger("testproject")

app = FastAPI(title="testproject")
app.add_middleware(RequestLoggingMiddleware)


@app.get("/health")
def health_check() -> dict[str, str]:
    """Trivial liveness endpoint, also used as the sample test target."""
    return {"status": "ok"}
