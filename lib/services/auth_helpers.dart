import 'dart:convert';

import 'package:caloreat_mobile/services/api_client.dart';

/// Django usernames equal the lower-cased email, so normalize before sending.
/// Values without "@" (e.g. a superuser username) are left untouched.
String normalizeEmail(String raw) {
  final value = raw.trim();
  return value.contains('@') ? value.toLowerCase() : value;
}

/// Extracts per-field messages from the register endpoint's 400 response:
/// `{"errors": {"email": [{"message": "...", "code": "..."}]}}`.
Map<String, String> parseRegisterErrors(ApiException error) {
  try {
    final decoded = jsonDecode(error.message);
    final errors = decoded is Map<String, dynamic> ? decoded['errors'] : null;
    if (errors is! Map<String, dynamic>) return const {};

    final result = <String, String>{};
    errors.forEach((field, items) {
      if (items is! List) return;
      final messages = items
          .map((item) => item is Map ? item['message'] : item)
          .whereType<String>();
      if (messages.isNotEmpty) result[field] = messages.join('\n');
    });
    return result;
  } on FormatException {
    return const {};
  }
}
