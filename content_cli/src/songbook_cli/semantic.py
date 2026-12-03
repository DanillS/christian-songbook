"""Offline sentence embeddings for semantic search (rubert-tiny2, ONNX int8).

The tokenizer is a from-scratch implementation of the HuggingFace
``BertTokenizer`` configuration shipped with the model (``do_lower_case=false``,
``do_basic_tokenize=true``), so the same text produces the same ids in Python
(build time) and Dart (query time).

Only used by the content pipeline. The app runs the same ONNX model through
``flutter_onnxruntime``; if the model is missing the app silently falls back to
TF-IDF + FTS.
"""

from __future__ import annotations

import unicodedata
from pathlib import Path

import numpy as np

SPECIAL_TOKENS = ("[PAD]", "[UNK]", "[CLS]", "[SEP]", "[MASK]")

# BERT's BasicTokenizer explicitly mentions these ranges.
_CJK_RANGES = (
    (0x4E00, 0x9FFF),
    (0x3400, 0x4DBF),
    (0x20000, 0x2A6DF),
    (0x2A700, 0x2B73F),
    (0x2B740, 0x2B81F),
    (0x2B820, 0x2CEAF),
    (0xF900, 0xFAFF),
    (0x2F800, 0x2FA1F),
)


def _is_cjk(cp: int) -> bool:
    return any(start <= cp <= end for start, end in _CJK_RANGES)


def _is_punctuation(ch: str) -> bool:
    cp = ord(ch)
    if 33 <= cp <= 47 or 58 <= cp <= 64 or 91 <= cp <= 96 or 123 <= cp <= 126:
        return True
    return unicodedata.category(ch).startswith("P")


def _clean_text(text: str) -> str:
    out: list[str] = []
    for ch in text:
        if ch == "\x00" or ch == "\ufffd" or ch in ("\u0000",):
            continue
        category = unicodedata.category(ch)
        if category in ("Cc", "Cf") and ch not in ("\t", "\n", "\r"):
            continue
        out.append(" " if ch.isspace() else ch)
    return "".join(out)


def _basic_tokenize(text: str) -> list[str]:
    text = _clean_text(text)
    padded = "".join(f" {ch} " if _is_cjk(ord(ch)) else ch for ch in text)
    spaced: list[str] = []
    for ch in padded:
        if _is_punctuation(ch):
            spaced.append(f" {ch} ")
        else:
            spaced.append(ch)
    return "".join(spaced).split()


class BertTokenizer:
    """HuggingFace-compatible WordPiece tokenizer for rubert-tiny2."""

    def __init__(
        self,
        vocab_path: str | Path,
        *,
        do_lower_case: bool = False,
        max_chars_per_word: int = 100,
    ) -> None:
        self.vocab = Path(vocab_path).read_text(encoding="utf-8").splitlines()
        self.token_to_id = {token: index for index, token in enumerate(self.vocab)}
        self.do_lower_case = do_lower_case
        self.max_chars_per_word = max_chars_per_word
        self.unk_id = self.token_to_id["[UNK]"]
        self.cls_id = self.token_to_id["[CLS]"]
        self.sep_id = self.token_to_id["[SEP]"]
        self.pad_id = self.token_to_id["[PAD]"]

    def _wordpiece(self, word: str) -> list[str]:
        if len(word) > self.max_chars_per_word:
            return ["[UNK]"]
        pieces: list[str] = []
        start = 0
        while start < len(word):
            end = len(word)
            piece = None
            while start < end:
                candidate = word[start:end]
                if start > 0:
                    candidate = "##" + candidate
                if candidate in self.token_to_id:
                    piece = candidate
                    break
                end -= 1
            if piece is None:
                return ["[UNK]"]
            pieces.append(piece)
            start = end
        return pieces

    def tokenize(self, text: str) -> list[str]:
        if self.do_lower_case:
            text = unicodedata.normalize("NFD", text)
            text = "".join(ch for ch in text if unicodedata.category(ch) != "Mn")
            text = text.lower()
        tokens: list[str] = []
        for word in _basic_tokenize(text):
            tokens.extend(self._wordpiece(word))
        return tokens

    def encode(
        self,
        text: str,
        max_length: int = 64,
        *,
        add_special_tokens: bool = True,
    ) -> list[int]:
        ids = [self.token_to_id.get(token, self.unk_id) for token in self.tokenize(text)]
        if add_special_tokens:
            ids = [self.cls_id, *ids, self.sep_id]
        if max_length > 0:
            ids = ids[:max_length]
            if add_special_tokens and ids[-1] != self.sep_id:
                ids[-1] = self.sep_id
        return ids


class EmbeddingModel:
    """Runs the int8 ONNX encoder and returns L2-normalized embeddings."""

    def __init__(
        self,
        model_path: str | Path,
        vocab_path: str | Path,
        *,
        threads: int = 4,
    ) -> None:
        import onnxruntime as ort

        options = ort.SessionOptions()
        options.intra_op_num_threads = threads
        options.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
        self.session = ort.InferenceSession(
            str(model_path),
            options,
            providers=["CPUExecutionProvider"],
        )
        self.tokenizer = BertTokenizer(vocab_path)
        self.input_names = {item.name for item in self.session.get_inputs()}
        self.output_name = self.session.get_outputs()[0].name
        self.dim = int(self.session.get_outputs()[0].shape[-1])

    def _batch(self, texts: list[str], max_length: int) -> tuple[np.ndarray, np.ndarray]:
        encoded = [self.tokenizer.encode(text, max_length) for text in texts]
        width = max(1, max(len(ids) for ids in encoded))
        input_ids = np.zeros((len(encoded), width), dtype=np.int64)
        attention = np.zeros((len(encoded), width), dtype=np.int64)
        for row, ids in enumerate(encoded):
            input_ids[row, : len(ids)] = ids
            attention[row, : len(ids)] = 1
        return input_ids, attention

    def embed(
        self,
        texts: list[str],
        *,
        max_length: int = 160,
        batch_size: int = 8,
    ) -> np.ndarray:
        vectors: list[np.ndarray] = []
        for offset in range(0, len(texts), batch_size):
            chunk = texts[offset : offset + batch_size]
            input_ids, attention = self._batch(chunk, max_length)
            feeds: dict[str, np.ndarray] = {
                "input_ids": input_ids,
                "attention_mask": attention,
            }
            if "token_type_ids" in self.input_names:
                feeds["token_type_ids"] = np.zeros_like(input_ids)
            hidden = self.session.run([self.output_name], feeds)[0]
            mask = attention.astype(np.float32)[:, :, None]
            pooled = (hidden * mask).sum(axis=1) / np.maximum(mask.sum(axis=1), 1e-9)
            norms = np.linalg.norm(pooled, axis=1, keepdims=True)
            vectors.append((pooled / np.maximum(norms, 1e-9)).astype(np.float32))
        return np.concatenate(vectors, axis=0)


def embedding_text(title: str, tags: list[str], body: str) -> str:
    """Text fed to the encoder for a song (title and tags matter for retrieval)."""
    tag_part = ", ".join(tags)
    return f"{title}. {tag_part}. {body}".strip()


def song_embeddings(
    model: EmbeddingModel,
    titles: list[str],
    tags: list[list[str]],
    bodies: list[str],
    *,
    max_length: int = 160,
    title_weight: float = 0.75,
) -> np.ndarray:
    """Blends a short title+tags vector with a full-lyrics vector.

    Lyrics alone dilute the topic ("радость пасхи" lands on a generic praise
    song), while titles alone miss paraphrases. 75/25 tested best on the demo
    catalog; both parts stay normalized, so the blend is a cosine-safe vector.
    """
    meta = model.embed(
        [embedding_text(title, tag_list, "") for title, tag_list in zip(titles, tags)],
        max_length=64,
    )
    lyrics = model.embed(bodies, max_length=max_length)
    vectors = title_weight * meta + (1.0 - title_weight) * lyrics
    norms = np.linalg.norm(vectors, axis=1, keepdims=True)
    return (vectors / np.maximum(norms, 1e-9)).astype(np.float32)

