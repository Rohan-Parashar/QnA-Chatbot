# Brain/qa_handler.py

import os
import shutil
from pathlib import Path
from dotenv import load_dotenv
from langchain_community.vectorstores import Chroma
from langchain_community.document_loaders import PyPDFLoader
from langchain.text_splitter import RecursiveCharacterTextSplitter
from langchain_google_genai import GoogleGenerativeAIEmbeddings, ChatGoogleGenerativeAI
from langchain.chains.combine_documents import create_stuff_documents_chain
from langchain.prompts import ChatPromptTemplate
from langchain.schema import Document  # Import Document schema

load_dotenv()

ROOT_DIR = Path(__file__).resolve().parent.parent
PDF_LIBRARY_PATH = ROOT_DIR / "PDF_Library"
CHROMA_PATH = ROOT_DIR / "chroma_db"

class QAHandler:
    def __init__(self):
        api_key = os.getenv("GEMINI_API_KEY")
        if not api_key:
            raise ValueError("🔴 GEMINI_API_KEY not found. Please set it in your .env file.")

        print("✅ API Key found. Initializing Gemini models...")
        self.llm = ChatGoogleGenerativeAI(model="gemini-pro", google_api_key=api_key)
        self.embeddings = GoogleGenerativeAIEmbeddings(model="models/embedding-001", google_api_key=api_key)
        
        self.vector_store = self._initialize_vector_store()
        self._ingest_pdfs_from_library()
        
        self.prompt = self._create_prompt_template()
        # We now create the document combination chain separately
        self.document_chain = create_stuff_documents_chain(self.llm, self.prompt)
        
        print("✅ QAHandler initialized and ready to query.")

    def _initialize_vector_store(self):
        return Chroma(
            persist_directory=str(CHROMA_PATH),
            embedding_function=self.embeddings
        )

    def _ingest_pdfs_from_library(self):
        print("🔎 Scanning PDF Library for new documents...")
        existing_files_metadata = self.vector_store.get().get('metadatas', [])
        existing_sources = {Path(meta['source']).name for meta in existing_files_metadata}
        
        new_files_ingested = 0
        for pdf_file in PDF_LIBRARY_PATH.glob("*.pdf"):
            if pdf_file.name not in existing_sources:
                print(f"⏳ Ingesting new document: {pdf_file.name}")
                self.process_pdf(str(pdf_file))
                new_files_ingested += 1
        
        if new_files_ingested == 0:
            print("✅ PDF Library is up-to-date.")
        else:
            print(f"✅ Ingested {new_files_ingested} new document(s).")
            
    def _create_prompt_template(self):
        return ChatPromptTemplate.from_template(
            """
            You are a helpful assistant. Answer the user's question based only on the following context.
            If the answer is not available in the context, say so. Do not try to make up an answer.

            Context:
            {context}

            Question:
            {input}

            Answer:
            """
        )

    def process_pdf(self, file_path: str):
        try:
            loader = PyPDFLoader(file_path)
            documents = loader.load()
            text_splitter = RecursiveCharacterTextSplitter(chunk_size=1000, chunk_overlap=200)
            chunks = text_splitter.split_documents(documents)
            self.vector_store.add_documents(chunks)
            print(f"✅ Successfully processed and added '{Path(file_path).name}' to the vector store.")
            return True
        except Exception as e:
            print(f"❌ Error processing PDF {file_path}: {e}")
            return False

    def answer_question(self, question: str) -> dict:
        """
        Answers a question by directly querying ChromaDB to get IDs,
        then passing the context to the LLM.
        """
        try:
            print(f"🤔 Querying vector store for: '{question}'")

            # Step 1: Run similarity search (returns list of (Document, score))
            retrieved_results = self.vector_store.similarity_search_with_relevance_scores(question, k=5)

            if not retrieved_results:
                return {"answer": "No relevant information found in the knowledge base.", "sources": []}

            # Step 2: Extract LangChain Document objects from the results
            context_docs = [doc for doc, _score in retrieved_results]

            # Step 3: Invoke the document chain with the retrieved context
            response = self.document_chain.invoke({
                "input": question,
                "context": context_docs
            })
            answer = response.get("answer", "Could not generate an answer from the context.")

            # Step 4: For each context doc, attempt a safe lookup of its stored ID and metadata
            sources = []
            for doc in context_docs:
                try:
                    src = doc.metadata.get("source", "Unknown")
                    page_meta = doc.metadata.get("page", None)

                    # Try to find the stored id for this (source, page) pair. Some vector stores
                    # return a dict with an 'ids' list; defensively handle missing keys.
                    lookup_where = {k: v for k, v in [("source", src), ("page", page_meta)] if v is not None}
                    lookup = self.vector_store.get(where=lookup_where) if lookup_where else {}
                    ids = lookup.get("ids") if isinstance(lookup, dict) else None
                    doc_id = ids[0] if ids and len(ids) > 0 else "N/A"
                except Exception as inner_e:
                    print(f"⚠️ Warning: failed to lookup id for doc {doc.metadata}: {inner_e}")
                    doc_id = "N/A"

                sources.append({
                    "id": doc_id,
                    "source": Path(doc.metadata.get("source", "Unknown")).name,
                    "page": (doc.metadata.get("page", -1) + 1) if isinstance(doc.metadata.get("page", None), int) else -1
                })

            print("✅ Answer and sources generated.")
            return {"answer": answer, "sources": sources}

        except Exception as e:
            # Log the full exception and re-raise to allow the API layer to
            # return a 500 with a useful error message to the client.
            print(f"❌ Error during question answering: {e}")
            raise RuntimeError(f"Error during question answering: {e}")


