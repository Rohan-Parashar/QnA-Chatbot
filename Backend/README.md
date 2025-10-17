# Backend - Run Instructions

This folder contains the FastAPI backend for the Chatbot project.

Quick start on Windows:

1. (Optional) Activate the virtual environment if you have one under `venv`:

   PowerShell:
   ```powershell
   .\start_backend.ps1
   ```

   Or using the batch script:
   ```powershell
   .\run_backend.bat
   ```

2. If you prefer to manually start the server without the helper scripts:

   ```powershell
   # from the project root
   python -m uvicorn Backend.main:app --reload --port 8000
   ```

Notes:
- If `uvicorn` isn't on your PATH, `python -m uvicorn` will run the module using the active Python interpreter.
- If you want to run inside a virtual environment, ensure you activate it before starting the server.
- The backend listens on port 8000 by default. Change the `--port` flag to run on a different port.
