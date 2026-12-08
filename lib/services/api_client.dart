import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:caloreat_mobile/config.dart';
import 'package:caloreat_mobile/models/portion_guide.dart';
import 'package:caloreat_mobile/models/review.dart';
import 'package:caloreat_mobile/models/catalog_food.dart';
import 'package:caloreat_mobile/models/user.dart';
import 'package:hive_ce/hive_ce.dart';

/// Exception thrown when an API request returns a non-2xx status code.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// HTTP client for the Caloreat Django REST Framework backend.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<PortionGuideResponse> getPortionGuides({
    String? mealType,
    String? token,
  }) async {
    final uri = _uri('/api/v1/portion-guides/').replace(
      queryParameters: mealType == null ? null : {'meal_type': mealType},
    );
    final response = await _client.get(
      uri,
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return PortionGuideResponse.fromJson(decoded);
  }

  Future<PortionGuide> createPortionGuide(
    Map<String, dynamic> guide, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri('/api/v1/portion-guides/'),
      headers: _jsonHeaders(token),
      body: jsonEncode(guide),
    );
    _ensureSuccess(response);
    return PortionGuide.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<PortionGuide> updatePortionGuide(
    int guideId,
    Map<String, dynamic> guide, {
    required String token,
  }) async {
    final response = await _client.put(
      _uri('/api/v1/portion-guides/$guideId/'),
      headers: _jsonHeaders(token),
      body: jsonEncode(guide),
    );
    _ensureSuccess(response);
    return PortionGuide.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> deletePortionGuide(int guideId, {required String token}) async {
    final response = await _client.delete(
      _uri('/api/v1/portion-guides/$guideId/'),
      headers: {'Authorization': 'Token $token'},
    );
    _ensureSuccess(response);
  }

  Map<String, String> _jsonHeaders(String token) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json; charset=UTF-8',
    'Authorization': 'Token $token',
  };

  // Obtain token for authentication
  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      body: {'username': username, 'password': password},
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded['token'];
  }

  static const Duration _requestTimeout = Duration(seconds: 15);
  bool isReviewsOffline = false;

  // Review model
  Future<List<Review>> getReviews({String? token}) async {
    try {
      final response = await _client
          .get(
            _uri('/api/v1/reviews/'),
            headers: {
              'Accept': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Token $token',
            },
          )
          .timeout(_requestTimeout);
      _ensureSuccess(response);

      final decoded = jsonDecode(response.body) as List<dynamic>;
      final reviews = decoded
          .map((item) => Review.fromJson(item as Map<String, dynamic>))
          .toList();

      isReviewsOffline = false;
      if (Hive.isBoxOpen('reviewBox')) {
        try {
          final box = Hive.box<Review>('reviewBox');
          await box.clear();
          await box.addAll(reviews);
        } catch (_) {
          // Ignore local cache write failures when live data succeeded.
        }
      }
      return reviews;
    } on ApiException {
      rethrow;
    } catch (_) {
      if (Hive.isBoxOpen('reviewBox')) {
        final cached = Hive.box<Review>('reviewBox').values.toList();
        if (cached.isNotEmpty) {
          isReviewsOffline = true;
          return cached;
        }
      }
      rethrow;
    }
  }

  Future<Review> createReview(Review review, {required String token}) async {
    final response = await _client
        .post(
          _uri('/api/v1/reviews/'),
          headers: _jsonHeaders(token),
          body: jsonEncode(review.toJson()),
        )
        .timeout(_requestTimeout);
    _ensureSuccess(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Review.fromJson(decoded);
  }

  Future<void> deleteReview(String reviewId, {required String token}) async {
    final response = await _client
        .delete(
          _uri('/api/v1/reviews/$reviewId/'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Token $token',
          },
        )
        .timeout(_requestTimeout);
    _ensureSuccess(response);
  }

  /// Membuat akun baru
  Future<Map<String, dynamic>> register(Map<String, dynamic> data) async {
    final response = await _client
        .post(
          _uri('/api/v1/auth/register/'),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json; charset=UTF-8',
          },
          body: jsonEncode(data),
        )
        .timeout(_requestTimeout);
    _ensureSuccess(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Menagambil current user
  Future<User> me({required String token}) async {
    final response = await _client
        .get(_uri('/api/v1/auth/me/'), headers: _jsonHeaders(token))
        .timeout(_requestTimeout);
    _ensureSuccess(response);
    return User.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// meng-invalidates token saat logout
  Future<void> logout({required String token}) async {
    final response = await _client
        .post(_uri('/api/v1/auth/logout/'), headers: _jsonHeaders(token))
        .timeout(_requestTimeout);
    _ensureSuccess(response);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, response.body);
  }

  Future<CatalogResponse> getCatalogFoods({
    String query = '',
    int page = 1,
  }) async {
    final params = <String, String>{'page': page.toString()};
    if (query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    final uri = _uri('/api/v1/catalog/').replace(queryParameters: params);
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(_requestTimeout);
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return CatalogResponse.fromJson(decoded);
  }
}
