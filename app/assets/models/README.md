# Semantic model

`rubert-tiny2-int8.onnx` is a dynamically quantized (int8 weights) ONNX export
of [cointegrated/rubert-tiny2](https://huggingface.co/cointegrated/rubert-tiny2),
originally exported by
[KvaytG/rubert-tiny2-onnx](https://huggingface.co/KvaytG/rubert-tiny2-onnx).

- Architecture: BERT, 3 layers, hidden 312, vocab 83 828
- Task: mean-pooled sentence embeddings, L2-normalized
- License: MIT (the base model and the ONNX export)
- Size: ~28 MB (quantized from ~111 MB float32)
- Tokenizer: `vocab.txt`, HuggingFace `BertTokenizer` (`do_lower_case=false`)

The quantization was done with `onnxruntime.quantization.quantize_dynamic`
(`QuantType.QInt8`). Embedding cosine similarity against float32 stays above
0.996 on the evaluation queries, while the file is 3.8× smaller.

The app never needs the network: the model is bundled as a Flutter asset and
runs through ONNX Runtime on the device. If loading or inference fails, search
falls back to the bundled TF-IDF index. Song vectors are precomputed at build
time by `content_cli` and stored in the `song_embedding` table.
