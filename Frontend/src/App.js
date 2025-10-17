// Frontend/src/App.js

import React, { useState } from 'react';
import './App.css';

function App() {
  const [file, setFile] = useState(null);
  const [question, setQuestion] = useState('');
  const [answer, setAnswer] = useState('');
  const [sources, setSources] = useState([]);
  const [uploadStatus, setUploadStatus] = useState('');
  const [isLoading, setIsLoading] = useState(false);

  const handleFileChange = (event) => {
    setFile(event.target.files[0]);
    setUploadStatus('');
  };

  const handleUpload = async () => {
    if (!file) {
      setUploadStatus('Please select a file first.');
      return;
    }
    const formData = new FormData();
    formData.append('file', file);

    setUploadStatus('Adding PDF to knowledge base... ⏳');
    setIsLoading(true);

    try {
      const response = await fetch('http://localhost:8000/upload-pdf/', {
        method: 'POST',
        body: formData,
      });

      if (!response.ok) {
        const errorData = await response.json().catch(() => ({}));
        if (response.status === 429) {
          setUploadStatus(`❌ Quota/Rate limit error: ${errorData.detail || 'Quota exceeded'}`);
          return;
        }
        throw new Error(errorData.detail || 'Failed to upload PDF.');
      }

      const data = await response.json();
      setUploadStatus(`✅ ${data.message}`);
    } catch (error) {
      setUploadStatus(`❌ Error: ${error.message}`);
    } finally {
      setIsLoading(false);
      setFile(null);
      const input = document.getElementById('file-input');
      if (input) input.value = null;
    }
  };

  const handleAskQuestion = async (e) => {
    if (e && e.preventDefault) e.preventDefault();
    if (!question.trim()) return;

    setIsLoading(true);
    setAnswer('');
    setSources([]);

    try {
      const response = await fetch('http://localhost:8000/ask/', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ text: question }),
      });

      if (!response.ok) {
        // Try to extract a helpful message from the backend's JSON error response.
        const errorData = await response.json().catch(() => ({}));
        const detail = errorData.detail || errorData.message || 'Failed to get an answer.';
        setAnswer(`❌ Error from server: ${detail}`);
        setSources([]);
        return;
      }

      const data = await response.json();
      setAnswer(data.answer);
      setSources(data.sources || []);
    } catch (error) {
      // Distinguish a network/fetch-level failure (fetch throws) from a server-thrown
      // error that we've already handled above. Provide actionable guidance when
      // the network is the issue (commonly CORS or backend not running).
      const msg = error && error.message ? error.message : String(error);
      if (msg.toLowerCase().includes('failed to fetch') || msg.toLowerCase().includes('networkerror')) {
        setAnswer(
          '❌ Network error: failed to contact the backend. This is often caused by the backend not running or a CORS restriction. ' +
            'Make sure the backend is running on http://localhost:8000 and that CORS allows the frontend origin.'
        );
      } else {
        setAnswer(`❌ Error: ${msg}`);
      }
      setSources([]);
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <div className="App">
      <header className="App-header">
        <h1>📚 Query Your PDF Knowledge Base</h1>
        <p>Powered by Gemini & Persistent ChromaDB</p>
      </header>

      <div className="container">
        <div className="main-content">
          <div className="column">
            <div className="card">
              <h2>Ask a Question</h2>
              <form onSubmit={handleAskQuestion}>
                <textarea
                  value={question}
                  onChange={(e) => setQuestion(e.target.value)}
                  placeholder="Ask anything about the documents in your library..."
                  rows={4}
                  disabled={isLoading}
                />
                <button type="submit" disabled={isLoading || !question.trim()}>
                  {isLoading ? 'Thinking...' : 'Get Answer'}
                </button>
              </form>
            </div>

            {answer && (
              <div className="card answer-card">
                <h2>Answer</h2>
                <p>{answer}</p>
                {sources.length > 0 && (
                  <div className="sources-container">
                    <h3>Sources:</h3>
                    <div className="sources-list">
                      {sources.map((source, index) => (
                        <div key={index} className="source-tag">
                          <div className="source-file">📄 {source.source} (Page: {source.page})</div>
                          {source.id && <div className="source-id">ID: {source.id}</div>}
                        </div>
                      ))}
                    </div>
                  </div>
                )}
              </div>
            )}
          </div>

          <div className="column">
            <div className="card">
              <h2>Add to Knowledge Base</h2>
              <p className="description">Upload a new PDF to expand the library.</p>
              <input id="file-input" type="file" accept=".pdf" onChange={handleFileChange} />
              <button onClick={handleUpload} disabled={isLoading || !file}>
                {isLoading ? 'Processing...' : 'Add to Library'}
              </button>
              {uploadStatus && <p className="status">{uploadStatus}</p>}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

export default App;