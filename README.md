# Chatbot

This repository contains a FastAPI backend and a React frontend for a PDF-based Q&A chatbot using Google's Gemini embeddings and a persistent Chroma vector store.

Quick start (backend):

1. Create and activate a Python virtual environment:

```powershell
python -m venv Backend\venv
.\Backend\venv\Scripts\Activate.ps1
```

2. Install requirements:

```powershell
pip install -r Backend\requirements.txt
```

3. Set your `GEMINI_API_KEY` in a `.env` file at the repo root and run the backend:

```powershell
python -m uvicorn Backend.main:app --reload --port 8000
```

Frontend quick start:

```powershell
cd Frontend
npm install
npm start
```

Notes:
- This repo contains local development helpers and a persistent vector store folder `chroma_db`.
- Do NOT commit large datasets or secrets (.env) to the public repository.

Automated push helpers:

- `scripts\create_and_push_github_repo_prompt.ps1`: interactive helper which prompts for your PAT securely and creates/pushes the repo.
- `scripts\push_to_github_one_shot.ps1`: prompts for GitHub username & repo name, temporarily bypasses execution policy for the session, and runs the interactive script.

Alternative (gh CLI):

If you have the GitHub CLI (`gh`) installed and authenticated, you can create and push the repo in one command:

```powershell
cd /d D:\Cotality\Chatbot
gh auth login
gh repo create Rohan-Parashar/QnA-Chatbot --public --source . --remote origin --push
```

This is the simplest automated route if `gh` is available.
