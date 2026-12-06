import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Base URL of our own AI backend. Empty = use the mock service.
/// Passed at build time: --dart-define=AI_BACKEND_URL=http://localhost:8787
/// Not a secret: the Groq key lives only in the backend (slide 42).
const aiBackendUrl = String.fromEnvironment('AI_BACKEND_URL');

/// A second Dio, separate from TheMealDB's: other base URL, other timeouts.
final aiDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: aiBackendUrl,
      connectTimeout: const Duration(seconds: 10),
      // Generation is slow (slide 51), so a much longer receive timeout
      // than TheMealDB's.
      receiveTimeout: const Duration(seconds: 60),
    ),
  );
});
