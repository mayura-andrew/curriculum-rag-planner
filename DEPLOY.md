# Deploying to cPanel with Git Version Control

| Part | Where it runs | URL |
|---|---|---|
| Frontend (static Next.js export) | files in `~/public_html` | https://www.artsresearch.lk |
| Backend (FastAPI) | Setup Python App, root `~/apps/api` | https://api.artsresearch.lk |

**How a deploy works:**
- cPanel's **Git Version Control** pulls this GitHub repo onto the server. You don't need SSH or GitHub Actions.
- When you click **Deploy HEAD Commit**, cPanel runs `.cpanel.yml`, which calls `deploy/cpanel_deploy.sh`. The script:
  1. Copies `backend/` to `~/apps/api`. It never overwrites `.env`, `chroma_db/`, `generated_plans/` or `app_database.db`.
  2. Runs `pip install`, but only when `requirements-prod.txt` changed.
  3. Restarts the API.
  4. Copies `web-dist/` (the prebuilt static site) into `~/public_html`.
- The script writes its log to `~/deploy.log`.

**Notes:**
- The frontend is built on your PC (`deploy/build-web.sh`) and committed as `web-dist/`. The server never runs `next build`, because shared-hosting memory limits kill it.
- No torch on the server. Retrieval uses ChromaDB's ONNX build of `all-MiniLM-L6-v2`. The first API request after a restart downloads the model (~80 MB) once.

## One-time setup

1. **SSL:** in **SSL/TLS Status**, run AutoSSL for `artsresearch.lk`, `www.artsresearch.lk` and `api.artsresearch.lk`. Create the `api` subdomain first under **Domains**.
2. **Python app:** in **Setup Python App** → Create, set:
   - Python **3.13** or **3.12**. Not 3.14: this host's LiteSpeed has no `lswsgi` for it, so the app returns 503.
   - Application root `apps/api`
   - Application URL `api.artsresearch.lk`
   - Startup file `passenger_wsgi.py`
   - Entry point `application`

   The deploy script finds the virtualenv itself (the newest version under `~/virtualenv/apps/api` that LiteSpeed supports).
3. **Backend `.env`:** create `~/apps/api/.env` from `backend/.env.example`. To see dotfiles in File Manager, turn on **Settings → Show Hidden Files**. You need:
   - at least one LLM key (Gemini or OpenAI)
   - `MONGODB_URI` (MongoDB Atlas M0 works)
   - `JWT_SECRET_KEY`: generate it with `python3 -c "import secrets; print(secrets.token_urlsafe(48))"`
4. **Vector index:** zip `backend/chroma_db` on your PC and upload it to `~/apps/api` with File Manager. Extract it there so the result is `~/apps/api/chroma_db/`. You only need to redo this when the curriculum PDFs change.
5. **Connect the repo:** in **Git Version Control** → Create, set:
   - Clone URL: `https://github.com/mayura-andrew/curriculum-rag-planner.git`
   - Repository path: `repositories/curriculum-rag-planner`
   - Name: `curriculum-rag-planner`

   After it clones, go to **Manage**, choose the branch to deploy (`main`, or `deploy/cpanel` for testing), and click **Update**.
6. **First deploy:** in Git Version Control → **Manage** → **Pull or Deploy**:
   1. Click **Update from Remote**.
   2. Click **Deploy HEAD Commit**.

   The first deploy runs `pip install` and takes several minutes. Watch `~/deploy.log`.

## Every update after that

1. Backend-only change: commit and push.
2. Frontend change: run `bash deploy/build-web.sh`, then commit and push. This includes `web-dist/`.
3. In cPanel → Git Version Control → **Manage** → **Pull or Deploy**, click **Update from Remote**, then **Deploy HEAD Commit**.

## Checks

- Open `https://api.artsresearch.lk/health` and expect `{"status":"healthy",…}`.
- Open `https://api.artsresearch.lk/api/v1/llm-status`. `active_provider` should be `gemini` or `openai`, not `ollama`.
- Load `https://www.artsresearch.lk`, sign up, log in, and generate a Grade 8 Civic plan.
- If something fails, read `~/deploy.log` (deploy) and `~/apps/api/stderr.log` (backend errors).

## Known limits

- Plan generation can take 30–90 s. If requests fail with 502 or 504, ask Register.lk to raise the request timeout.
- Saved plans are JSON files in `~/apps/api/generated_plans/`. Back that folder up.
- If the repo working copy on the server has local changes, cPanel refuses to deploy. Don't edit files inside `~/repositories/`.
