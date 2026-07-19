# testproject — Docker container deployment target (per PROJECT_PROFILE.md).
# Minimal single-stage image: FastAPI app served by uvicorn.
FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app ./app

EXPOSE 8000

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
