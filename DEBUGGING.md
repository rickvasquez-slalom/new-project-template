# Debugging Guide — Python / FastAPI

This guide covers how to debug your FastAPI application and tests locally using VSCode with debugpy.

## Prerequisites

Ensure `debugpy` is installed in your virtual environment:

```bash
pip install debugpy
```

This is included in the project dependencies for development.

## Starting a Debug Session

### Debug the Application

1. Open the project in VSCode
2. Navigate to the **Run and Debug** panel (Cmd+Shift+D on macOS, Ctrl+Shift+D on Linux/Windows)
3. Select **"Python: Debug App"** from the configuration dropdown
4. Click the **Play** button or press F5
5. The app will start in debug mode with the integrated terminal visible

The debugger runs `uvicorn app.main:app --reload` under debugpy (see
`.vscode/launch.json`'s "Python: Debug App" config) — matching how the app
is actually started via the Makefile's `dev` target. There is no bare
`main.py` script at the repo root; the FastAPI app instance lives at
`app/main.py` (imported as `app.main:app`), so it's launched through
uvicorn's module runner rather than as a standalone script.

### Debug the Test Suite

1. Open the **Run and Debug** panel
2. Select **"Python: Debug Tests"** from the dropdown
3. Click **Play** or press F5
4. pytest will run all tests in the `tests/` directory in debug mode

## Setting Breakpoints and Inspecting State

### Setting Breakpoints

- Click on the left margin (gutter) next to a line number to toggle a breakpoint
- A red circle appears when a breakpoint is set
- Conditional breakpoints: right-click the breakpoint dot, select **"Edit Breakpoint"**, and enter a condition (e.g., `len(items) > 5`)
- Logpoints: right-click and select **"Add Logpoint"** to log a value without stopping execution

### Inspecting State During Execution

When the debugger pauses at a breakpoint:

- **Variables panel** (left sidebar): Shows local variables, their types, and values. Expand nested objects to inspect fields.
- **Watch panel**: Add custom expressions to monitor (e.g., `len(request_list)`, `current_user.id`)
- **Debug Console**: Type expressions directly to evaluate them in the current scope:
  ```
  > items[0].name
  > request.headers
  > db.session.query(User).count()
  ```
- **Call Stack**: Shows the call stack; click any frame to jump to it and inspect variables at that level

### Async Debugging

FastAPI is built on async/await. When debugging async code:

- Breakpoints work normally in async functions
- The **Debug Console** supports awaiting expressions (prefix with `await`):
  ```
  > await db.get_user(1)
  ```
- If stepping through async code feels unintuitive (jumping between tasks), this is normal — Python's async debugger doesn't linearize execution like sync code
- Use the **Call Stack** view to understand which coroutine you're in

## Common Gotchas

### Uvicorn Auto-Reload Interference

If you have uvicorn configured with `reload=True` (auto-reload on file changes), the debugger may not work as expected because uvicorn restarts the process. To debug:

1. Temporarily disable auto-reload in your app configuration
2. Or: In `main.py`, use `uvicorn.run()` with `reload=False` when debugging, or set an environment variable to control it:
   ```python
   import os
   uvicorn.run(app, reload=os.getenv("UVICORN_RELOAD", "false").lower() == "true")
   ```

### Breakpoint Not Hit / Debugger Not Stopping

- Ensure the file is saved before debugging
- Check that the breakpoint is on an executable line (not a comment or import)
- If using a custom entry point, update `launch.json` to point to the correct file
- Restart the debugger (stop and play again)

### Module/Import Errors

- If you see "ModuleNotFoundError" when debugging, your virtual environment may not be activated or `debugpy` may not have been installed
- Verify the venv is active: `which python` should show a path inside your project's `venv/` directory (see `Makefile`'s `install` target)
- Reinstall dependencies: `pip install -r requirements.txt` (this project has no `pyproject.toml`/`setup.py`, so `pip install -e .` does not apply)

### Async Stack Traces Are Incomplete

When stepping through deeply nested async code, the call stack may not show all intermediate coroutines. This is a limitation of Python's async debugging. Use the **Debug Console** to print state explicitly:

```python
print(f"Current request: {request.url}")
```

## Enabling Debug-Level Logging

FastAPI and related libraries (uvicorn, starlette) use Python's `logging` module. To see verbose logs during debugging:

### In Your Application

Add this to your `main.py` or a logging configuration file:

```python
import logging

# Set root logger to DEBUG
logging.basicConfig(level=logging.DEBUG)

# Set specific loggers to DEBUG
logging.getLogger("uvicorn").setLevel(logging.DEBUG)
logging.getLogger("uvicorn.access").setLevel(logging.DEBUG)
logging.getLogger("starlette").setLevel(logging.DEBUG)
logging.getLogger("fastapi").setLevel(logging.DEBUG)
```

Or use an environment variable approach:

```python
import logging
import os

log_level = os.getenv("LOG_LEVEL", "INFO")
logging.basicConfig(
    level=getattr(logging, log_level.upper()),
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s"
)
```

Then start debugging with `LOG_LEVEL=DEBUG`.

### In Tests

When debugging tests, add logging configuration in your `conftest.py` or at the top of your test file:

```python
import logging

# Enable debug logging for all tests
logging.basicConfig(level=logging.DEBUG)
```

### Viewing Logs During Debug

Logs will appear in the **Debug Console** (integrated terminal in VSCode) while the debugger is running. Filter by logger name in the console to reduce noise.

## Remote / In-Container Debugging

If you need to debug a containerized FastAPI app or a remote deployment, uncomment the **"Python: Attach Remote"** configuration in `.vscode/launch.json` and fill in:

- `host`: The remote machine's IP or hostname
- `port`: The debugpy listening port (typically 5678)
- `localRoot`: Path to your project locally
- `remoteRoot`: Path to the project inside the container/remote

Then, in your containerized app, start debugpy before the app:

```python
import debugpy

# Listen on all interfaces, port 5678
debugpy.listen(("0.0.0.0", 5678))
print("Debugger listening on port 5678...")

# Start the app after debugpy is listening
uvicorn.run(app, host="0.0.0.0", port=8000)
```

Expose port 5678 in your Docker configuration and connect from VSCode.

## Tips for Efficient Debugging

- **Use conditional breakpoints** to avoid stopping on every iteration of a loop
- **Logpoints** are faster than breakpoints for high-volume code paths
- **Watch expressions** for values you check repeatedly (e.g., database row counts)
- **Step over (F10)** library code you don't need to inspect; **step into (F11)** your own code
- **Debug Console** is quicker than adding print statements and re-running

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Debugger won't start | Ensure `.venv` is active and `debugpy` is installed |
| Breakpoint not hit | Check file is saved, breakpoint is on executable line, restart debugger |
| Async code seems jumpy | This is normal; use Debug Console to inspect state at specific points |
| Module import errors | Activate venv, ensure `pip install -r requirements.txt` was run |
| Uvicorn reloads during debug | Disable `reload=True` in FastAPI config for debugging sessions |

