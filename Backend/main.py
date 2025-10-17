# Backend/main.py

import os
import sys
import shutil
from pathlib import Path
from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from typing import List, Optional

# Add the parent directory to the Python path
sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))
from Brain.qa_handler import QAHandler, PDF_LIBRARY_PATH

# Initialize FastAPI app
app = FastAPI(title="Q&A Chatbot API")

# Configure CORS
# During local development we accept requests from common localhost variants/ports.
origins = [
    "http://localhost:3000",
    "http://127.0.0.1:3000",
    "http://localhost:3001",
    "http://127.0.0.1:3001",
    "http://localhost:3002",
    "http://127.0.0.1:3002",
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Create the PDF library directory if it doesn't exist
PDF_LIBRARY_PATH.mkdir(exist_ok=True)

# Single instance of QAHandler to manage the persistent vector store
qa_handler = QAHandler()

# --- API Models ---
class QuestionRequest(BaseModel):
    text: str

class Source(BaseModel):
    id: str  # <<< ADD THIS LINE
    source: str
    page: int

class AnswerResponse(BaseModel):
    answer: str
    sources: List[Source] = Field(default_factory=list)

# --- API Endpoints ---
@app.get("/")
def read_root():
    return {"status": "API is running", "knowledge_base": "persistent"}

@app.post("/upload-pdf/")
async def upload_pdf(file: UploadFile = File(...)):
    if file.content_type != 'application/pdf':
        raise HTTPException(status_code=400, detail="Invalid file type. Only PDFs are allowed.")
    
    try:
        # Save the file to the PDF_Library
        file_path = PDF_LIBRARY_PATH / file.filename
        
        with open(file_path, "wb") as buffer:
            shutil.copyfileobj(file.file, buffer)
            
        # Ingest the new PDF into the existing vector store
        success = qa_handler.process_pdf(str(file_path))
        
        if success:
            return {"message": f"'{file.filename}' added to the knowledge base."}
        else:
            raise HTTPException(status_code=500, detail="Failed to process and ingest the PDF.")

    except Exception as e:
        # Surface quota/rate-limit errors as 429 so the frontend can show a clear message.
        msg = str(e)
        lower = msg.lower()
        if 'quota' in lower or 'rate-limit' in lower or '429' in lower or 'exceeded' in lower:
            detail = (
                "The embedding API returned a quota/rate-limit error when processing the PDF. "
                "Check your GEMINI_API_KEY usage, quotas, and billing (https://ai.google.dev/gemini-api/docs/rate-limits). "
                f"Details: {msg}"
            )
            raise HTTPException(status_code=429, detail=detail)

        raise HTTPException(status_code=500, detail=f"An error occurred: {msg}")

@app.post("/ask/", response_model=AnswerResponse)
async def ask_question(request: QuestionRequest):
    if not request.text.strip():
        raise HTTPException(status_code=400, detail="Question text cannot be empty.")
    
    try:
        result = qa_handler.answer_question(request.text)
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"An error occurred: {str(e)}")