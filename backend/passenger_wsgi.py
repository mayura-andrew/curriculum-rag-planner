"""
cPanel "Setup Python App" entrypoint (Phusion Passenger speaks WSGI only).
Startup file: passenger_wsgi.py   Entry point: application
"""
import os
import sys

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, BASE_DIR)
os.chdir(BASE_DIR)  # relative paths (./chroma_db, .env, sqlite) resolve here

# chromadb requires sqlite3 >= 3.35; swap in the bundled modern build if present.
try:
    __import__("pysqlite3")
    sys.modules["sqlite3"] = sys.modules.pop("pysqlite3")
except ImportError:
    pass

from a2wsgi import ASGIMiddleware  # noqa: E402
from main import app  # noqa: E402

application = ASGIMiddleware(app)
