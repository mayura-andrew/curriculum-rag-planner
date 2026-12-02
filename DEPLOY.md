# Deploying to cPanel (Register.lk Core 3+ or similar)

| Part | cPanel tool | App root (example) | URL | Entry |
|---|---|---|---|---|
| Backend (FastAPI) | Setup Python App | `apps/api` | `api.example.com` | `passenger_wsgi.py` → `application` |
| Frontend (Next.js) | Setup Node.js App | `apps/web` | `example.com` | `server.js` |

Keep the app roots **outside** `public_html`. cPanel writes its own `.htaccess` into the domain's document root.

## How it fits shared hosting

- **No torch on the server.** Retrieval uses `all-MiniLM-L6-v2` through ChromaDB's bundled ONNX build (onnxruntime). It produces the same vectors as sentence-transformers, so the index stays compatible. The production venv is about 630 MB and 22k files.
- **FastAPI on Passenger:** `backend/passenger_wsgi.py` wraps the ASGI app with `a2wsgi`. It also swaps in `pysqlite3-binary`, because ChromaDB needs sqlite 3.35+.
- **Next.js is built in GitHub Actions** (`output: 'standalone'`), never on the server.
- On the first request after a restart, the ONNX model (~80 MB) downloads to `~/.cache/chroma/`. The first call is slow and later calls are fast.

## One-time setup

1. **Subdomain and SSL:** create `api.example.com`, then run AutoSSL for both domains.
2. **Setup Python App:** pick the highest Python available (3.11 or 3.12). Set app root `apps/api`, URL `api.example.com`, startup file `passenger_wsgi.py`, entry point `application`. Copy the `source …/bin/activate` path that the page shows.
3. **Setup Node.js App:** Node 20, app root `apps/web`, URL `example.com`, startup file `server.js`. Don't click "Run NPM Install", because the bundle already includes `node_modules`.
4. **Backend `.env`:** copy `backend/.env.example` to `~/apps/api/.env` and fill it in. You need at least one LLM key (there is no Ollama on shared hosting), a `MONGODB_URI` (the MongoDB Atlas M0 free tier works), and a random `JWT_SECRET_KEY`.
5. **Vector index:** build it locally, then upload it once:
   ```bash
   cd backend
   pip install -r requirements-prod.txt pypdf langchain-text-splitters
   PYTHONPATH=. python app/ingestion/ingest_chroma.py
   python patch_812_metadata.py && python patch_842_metadata.py && python patch_843_outcomes.py
   tar czf chroma_db.tgz chroma_db
   scp -P <port> chroma_db.tgz <user>@<host>:apps/api/ && ssh -p <port> <user>@<host> 'cd apps/api && tar xzf chroma_db.tgz && rm chroma_db.tgz'
   ```
   The index is about 31 MB. Re-upload it only when the curriculum PDFs change.
6. **SSH key for CI:** in cPanel → SSH Access, generate or import a key and authorize it. Put the private key in a GitHub secret.

## GitHub configuration

Set these under **Settings → Secrets and variables → Actions**.

**Secrets:** `CPANEL_HOST`, `CPANEL_USER`, `CPANEL_PORT`, `CPANEL_SSH_KEY`

**Variables:**

| Name | Example |
|---|---|
| `NEXT_PUBLIC_API_BASE_URL` | `https://api.example.com` (no `/api/v1`) |
| `API_APP_DIR` | `apps/api` |
| `WEB_APP_DIR` | `apps/web` |
| `PYTHON_VENV_ACTIVATE` | `virtualenv/apps/api/3.11/bin/activate` |

Pushing to `main` (or running the workflow by hand) builds the frontend, rsyncs both apps, runs `pip install`, and restarts both through `tmp/restart.txt`.

The rsync step never deletes these server-side files: `.env`, `chroma_db/`, `generated_plans/` (saved lesson plans) and `app_database.db`.

## Check that it works

- Open `https://api.example.com/health` and expect `{"status":"healthy",…}`.
- Open `https://api.example.com/api/v1/llm-status`. `active_provider` should be `gemini` or `openai`, not `ollama`.
- Load the site, sign up, and generate a Grade 8 Civic plan.
- If something fails, read `apps/api/stderr.log` and the Python app's log in cPanel.

## Known limits

- Plan generation can take 30–90 s. If the host's proxy times out first (often 60–300 s), ask Register.lk support about the Passenger/LiteSpeed request timeout.
- Saved plans are JSON files in `generated_plans/` on the server. Back that folder up.
