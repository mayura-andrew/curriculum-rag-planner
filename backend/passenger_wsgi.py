"""
cPanel "Setup Python App" entrypoint (Phusion Passenger speaks WSGI only).
Startup file: passenger_wsgi.py   Entry point: application
"""
import os
import sys

# Shared hosting: the server has ~96 CPUs but a small per-account memory/process
# limit. Native libraries size thread pools and buffers per CPU at import time
# (OpenBLAS died with "Memory allocation still failed"), so cap them before any
# import. Must run before numpy/onnxruntime/chromadb load.
for _var, _val in {
    "OPENBLAS_NUM_THREADS": "1",
    "OMP_NUM_THREADS": "1",
    "MKL_NUM_THREADS": "1",
    "NUMEXPR_NUM_THREADS": "1",
    "RAYON_NUM_THREADS": "1",        # HuggingFace tokenizers
    "TOKENIZERS_PARALLELISM": "false",
    "TOKIO_WORKER_THREADS": "2",     # chromadb's Rust runtime
}.items():
    os.environ.setdefault(_var, _val)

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
