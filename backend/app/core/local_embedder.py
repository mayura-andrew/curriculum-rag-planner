"""
Lightweight all-MiniLM-L6-v2 embedder.

Production (shared hosting): uses ChromaDB's bundled ONNX build of
all-MiniLM-L6-v2 via onnxruntime (~80 MB, no torch). It produces the same
384-dim normalized vectors as sentence-transformers' all-MiniLM-L6-v2, so an
index built with either backend stays queryable by the other.

Development: if sentence-transformers is installed and EMBEDDER_BACKEND is
set to "sentence-transformers", that is used instead.

Exposes an `encode()` compatible with the subset of the SentenceTransformer
API this codebase uses: `encode(str) -> np.ndarray[384]`,
`encode(list[str]) -> np.ndarray[n, 384]`, both supporting `.tolist()`.
"""
import logging
import os
from threading import Lock
from typing import List, Union

import numpy as np

logger = logging.getLogger("LocalEmbedder")

MODEL_NAME = "sentence-transformers/all-MiniLM-L6-v2"

_instance = None
_lock = Lock()


class MiniLMEmbedder:
    def __init__(self):
        backend = os.getenv("EMBEDDER_BACKEND", "onnx").strip().lower()
        self._st_model = None
        self._onnx_fn = None

        if backend in ("sentence-transformers", "st", "torch"):
            from sentence_transformers import SentenceTransformer
            self._st_model = SentenceTransformer(MODEL_NAME)
            logger.info("Embedder: sentence-transformers (%s)", MODEL_NAME)
        else:
            from chromadb.utils.embedding_functions import ONNXMiniLM_L6_V2
            self._onnx_fn = ONNXMiniLM_L6_V2()
            logger.info("Embedder: ONNX all-MiniLM-L6-v2 (onnxruntime)")

    def encode(self, texts: Union[str, List[str]], **kwargs) -> np.ndarray:
        single = isinstance(texts, str)
        batch = [texts] if single else list(texts)

        if self._st_model is not None:
            vecs = self._st_model.encode(batch, show_progress_bar=False)
            vecs = np.asarray(vecs, dtype=np.float32)
        else:
            vecs = np.asarray(self._onnx_fn(batch), dtype=np.float32)

        return vecs[0] if single else vecs


def get_embedder() -> MiniLMEmbedder:
    """Process-wide singleton so the model loads once per worker."""
    global _instance
    with _lock:
        if _instance is None:
            _instance = MiniLMEmbedder()
    return _instance


def cosine_similarity(a: np.ndarray, b: np.ndarray) -> float:
    denom = float(np.linalg.norm(a) * np.linalg.norm(b))
    if denom == 0.0:
        return 0.0
    return float(np.dot(a, b) / denom)
