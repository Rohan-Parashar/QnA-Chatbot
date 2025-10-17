@echo off
SETLOCAL
SET VENV_SCRIPTS=%~dp0venv\Scripts
IF EXIST "%VENV_SCRIPTS%\activate.bat" (
  echo Activating virtualenv from %VENV_SCRIPTS%\activate.bat
  call "%VENV_SCRIPTS%\activate.bat"
) ELSE (
  echo No virtualenv activate.bat found in %VENV_SCRIPTS%. Using system Python.
)

echo Starting backend with: python -m uvicorn Backend.main:app --reload --port 8000
python -m uvicorn Backend.main:app --reload --port 8000
