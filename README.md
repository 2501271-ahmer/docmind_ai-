# DocuMind AI

> **Talk with your documents.** A full-stack document Q&A, citation, and study assistant built with **FastAPI**, **Qdrant**, **Groq**, and **Flutter**.

---

## Features

- **Multi-Format Document Ingestion** — Upload PDF, DOCX, PPTX, XLSX, CSV, TXT, MD, JSON, and HTML (up to 20 MB), plus legacy `.doc`/`.ppt`/`.xls` via LibreOffice.
- **Built-in OCR** — Automatically extracts text from scanned PDFs and embedded images inside DOCX/PPTX files using `rapidocr-onnxruntime`.
- **Grounded Q&A with Citations** — Retrieves top matching chunks from local Qdrant (`fastembed` `BAAI/bge-small-en-v1.5`) and answers strictly from your sources with clickable `[1]`, `[2]` citation chips.
- **Study Tools** — Generate **Summaries**, interactive **Quizzes**, and 3D-flip **Flashcards** from any indexed document.
- **Export Chats** — Save any conversation (with cited sources) as a `.txt` file.
- **Responsive Flutter UI** — Adapts between a mobile bottom bar and a desktop/web `NavigationRail` + split-pane Chat, with persistent **Dark / Light / System** themes.

---

## Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Frontend** | Flutter, `flutter_riverpod`, `go_router`, `dio`, `file_picker`, `google_fonts`, `shared_preferences` |
| **Backend** | Python FastAPI, Uvicorn, SQLite (`sqlite3`) |
| **Parsing & OCR** | PyMuPDF (`pymupdf`), `markitdown[all]`, `rapidocr-onnxruntime` |
| **Embeddings & Vector DB** | `fastembed` (`BAAI/bge-small-en-v1.5`), `qdrant-client` (local `./qdrant_data`) |
| **LLM** | Groq API (`groq` SDK) |

---

## Quick Start

### 1. Backend

```powershell
cd backend
copy .env.example .env
# Add your GROQ_API_KEY and GROQ_MODEL in backend/.env

.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --reload
```

Verify the server is running at `http://127.0.0.1:8000/health` (`{"status": "ok"}`).

### 2. Frontend (Flutter)

```powershell
flutter pub get
flutter run -d chrome    # or: flutter run -d windows
```

> The backend URL is configured in a single constant `kBaseUrl` inside `lib/api.dart`.

---

## Running Tests

**Backend:**
```powershell
cd backend
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

**Flutter:**
```powershell
flutter analyze
flutter test
```

---

## Project Structure

```text
docmind_ai/
├── backend/
│   ├── app/
│   │   ├── main.py       # FastAPI routes
│   │   ├── config.py     # Env & path configuration
│   │   ├── db.py         # SQLite tables & helpers
│   │   ├── parser.py     # Multi-format parsing + OCR
│   │   ├── rag.py        # Chunking, embeddings & Qdrant
│   │   └── llm.py        # Groq Q&A & study generation
│   ├── tests/
│   │   └── test_docmind.py
│   ├── .env.example
│   └── requirements.txt
├── lib/
│   ├── main.dart         # App entry, GoRouter & responsive nav
│   ├── api.dart          # Dio client & Riverpod providers
│   ├── theme.dart        # Dark/Light themes & persistence
│   ├── widgets.dart      # Shared UI components
│   └── screens/          # Welcome, Documents, Chat, Citation, Study, Settings
└── README.md
```
