/// Offline rubert-tiny2 sentence encoder (int8 ONNX, bundled asset).
///
/// The app extracts the 28 MB model next to the database once, runs it through
/// ONNX Runtime on the device and keeps the session for the app's lifetime.
/// Any failure is non-fatal: search falls back to TF-IDF + FTS.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'bert_tokenizer.dart';
import 'query_encoder.dart';
import 'vectors.dart';

class EmbeddingModel {
  EmbeddingModel._(this._session, this._tokenizer);

  static const String modelAsset = 'assets/models/rubert-tiny2-int8.onnx';
  static const String vocabAsset = 'assets/models/vocab.txt';
  static const int maxTokens = 64;
  static const int dimensions = 312;

  final OrtSession _session;
  final BertTokenizer _tokenizer;

  static Future<EmbeddingModel> load() async {
    final vocab = await rootBundle.loadString(vocabAsset);
    final tokenizer = BertTokenizer.fromVocab(vocab);
    final runtime = OnnxRuntime();
    final session = await runtime.createSessionFromAsset(
      modelAsset,
      options: OrtSessionOptions(intraOpNumThreads: 2, interOpNumThreads: 1),
    );
    return EmbeddingModel._(session, tokenizer);
  }

  /// Encodes [text] into an L2-normalized 312-dim vector.
  Future<Float32List> embed(String text) async {
    final ids = _tokenizer.encode(text, maxLength: maxTokens);
    final shape = [1, ids.length];
    final inputs = <String, OrtValue>{};
    var outputs = <String, OrtValue>{};
    try {
      inputs['input_ids'] = await OrtValue.fromList(Int64List.fromList(ids), shape);
      inputs['attention_mask'] = await OrtValue.fromList(
        Int64List.fromList(List<int>.filled(ids.length, 1)),
        shape,
      );
      inputs['token_type_ids'] = await OrtValue.fromList(
        Int64List(ids.length),
        shape,
      );

      outputs = await _session.run(inputs);
      final output = outputs['last_hidden_state'] ??
          (outputs.isNotEmpty ? outputs.values.first : null);
      if (output == null) {
        throw StateError('ONNX model returned no output');
      }

      final flat = await output.asFlattenedList();
      if (flat.isEmpty || flat.length % ids.length != 0) {
        throw StateError('Unexpected embedding shape: ${flat.length}');
      }
      final hidden = Float32List(flat.length);
      for (var i = 0; i < flat.length; i++) {
        hidden[i] = (flat[i] as num).toDouble();
      }
      return meanPool(hidden, ids.length, hidden.length ~/ ids.length);
    } finally {
      for (final value in inputs.values) {
        await value.dispose();
      }
      for (final value in outputs.values) {
        await value.dispose();
      }
    }
  }

  Future<void> close() => _session.close();
}

/// Lazily loads the model once and degrades to TF-IDF on any failure.
class EmbeddingService implements QueryEncoder {
  EmbeddingService._();

  static final EmbeddingService instance = EmbeddingService._();

  Future<EmbeddingModel?>? _loading;
  bool _disabled = false;
  final Map<String, Float32List> _cache = {};

  bool get isDisabled => _disabled;

  Future<EmbeddingModel?> _ensureLoaded() {
    if (_disabled) return Future.value(null);
    return _loading ??= EmbeddingModel.load().then<EmbeddingModel?>(
      (model) {
        debugPrint('semantic: rubert-tiny2 loaded (${EmbeddingModel.dimensions}d)');
        return model;
      },
      onError: (Object error, StackTrace stack) {
        _disabled = true;
        debugPrint('semantic: ONNX unavailable, using TF-IDF fallback: $error');
        return null;
      },
    );
  }

  @override
  Future<Float32List?> embedQuery(String text) async {
    final normalized = text.trim();
    if (normalized.isEmpty) return null;
    final cached = _cache[normalized];
    if (cached != null) return cached;

    final model = await _ensureLoaded();
    if (model == null) return null;
    try {
      final vector = await model.embed(normalized).timeout(const Duration(seconds: 12));
      if (_cache.length > 64) _cache.remove(_cache.keys.first);
      _cache[normalized] = vector;
      return vector;
    } on Object catch (error) {
      debugPrint('semantic: inference failed, keeping lexical search: $error');
      return null;
    }
  }
}
