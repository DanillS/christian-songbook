/// Abstraction over the local sentence encoder used by search.
///
/// Implemented by [EmbeddingService] in the app and by fakes in tests, so the
/// repository never depends on ONNX Runtime directly.
library;

import 'dart:typed_data';

abstract class QueryEncoder {
  /// Returns a normalized query vector, or `null` when the model is unavailable.
  Future<Float32List?> embedQuery(String text);
}
