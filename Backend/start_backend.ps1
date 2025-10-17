<#
PowerShell helper to activate the project's virtual environment (if present)
and start the FastAPI app using `python -m uvicorn` so `uvicorn` doesn't need
to be installed on the global PATH.

Usage:
  Open PowerShell and run this script from the repository root or directly:
    cd d:\Cotality\Chatbot\Backend
    .\start_backend.ps1

#>
$venvActivate = Join-Path $PSScriptRoot 'venv\Scripts\Activate.ps1'
if (Test-Path $venvActivate) {
    Write-Host "Activating virtualenv at: $venvActivate"
    & $venvActivate
} else {
    Write-Host "No virtualenv activation script found at $venvActivate"
    Write-Host "Proceeding with the current Python environment."
}

Write-Host "Starting uvicorn via: python -m uvicorn Backend.main:app --reload --port 8000"
python -m uvicorn Backend.main:app --reload --port 8000
