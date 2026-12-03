/// Small vector helpers shared by the semantic index and tests.
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// Decodes a little-endian float32 BLOB produced by the content pipeline.
Float32List float32FromBlob(Uint8List bytes) {
  final count = bytes.lengthInBytes ~/ 4;
  final result = Float32List(count);
  final data = ByteData.sublistView(bytes);
  for (var i = 0; i < count; i++) {
    result[i] = data.getFloat32(i * 4, Endian.little);
  }
  return result;
}

/// Dot product of two already normalized vectors (i.e. cosine similarity).
double cosineSimilarity(Float32List a, Float32List b) {
  final length = a.length < b.length ? a.length : b.length;
  var sum = 0.0;
  for (var i = 0; i < length; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

/// Mean-pools `[tokens, dim]` hidden states and L2-normalizes the result.
Float32List meanPool(Float32List hidden, int tokens, int dim) {
  final vector = Float32List(dim);
  if (tokens <= 0) return vector;
  for (var t = 0; t < tokens; t++) {
    final base = t * dim;
    for (var d = 0; d < dim; d++) {
      vector[d] += hidden[base + d];
    }
  }
  var normSquared = 0.0;
  for (var d = 0; d < dim; d++) {
    vector[d] /= tokens;
    normSquared += vector[d] * vector[d];
  }
  final norm = normSquared == 0 ? 1.0 : math.sqrt(normSquared);
  for (var d = 0; d < dim; d++) {
    vector[d] /= norm;
  }
  return vector;
}
