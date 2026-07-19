#!/usr/bin/env sh
set -e

echo "Running gofmt..."
UNFORMATTED=$(gofmt -l .)
if [ -n "$UNFORMATTED" ]; then
  echo "gofmt found issues in:"
  echo "$UNFORMATTED"
  echo "Run: gofmt -w ."
  exit 1
fi

echo "Running go vet..."
go vet ./...

echo "Running tests..."
{{TEST_COMMAND}}
