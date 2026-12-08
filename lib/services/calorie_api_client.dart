import 'dart:convert';

import 'package:caloreat_mobile/config.dart';
import 'package:caloreat_mobile/models/calorie_models.dart';
import 'package:http/http.dart' as http;

class CalorieApiException implements Exception {
  const CalorieApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class CalorieApiClient {
  CalorieApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: query);

  Map<String, String> _headers(String token, {bool json = false}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json; charset=UTF-8',
    'Authorization': 'Token $token',
  };

  Future<http.Response> _send(Future<http.Response> request) async {
    final response = await request.timeout(const Duration(seconds: 15));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }

    var message = 'Permintaan gagal (${response.statusCode}).';
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        final detail = body['detail'] ?? body['error'];
        if (detail != null) {
          message = detail.toString();
        } else if (body.isNotEmpty) {
          message = body.entries
              .map((entry) {
                final value = entry.value;
                final description = value is List
                    ? value.join(' ')
                    : value.toString();
                return '${entry.key}: $description';
              })
              .join('; ');
        }
      }
    } catch (_) {
      if (response.body.isNotEmpty) message = response.body;
    }
    throw CalorieApiException(response.statusCode, message);
  }

  Future<CalorieProfile> getProfile(String token) async {
    final response = await _send(
      _client.get(_uri('/api/v1/calorie/profile/'), headers: _headers(token)),
    );
    return CalorieProfile.fromJson(jsonDecode(response.body));
  }

  Future<CalorieProfile> saveProfile(
    String token,
    Map<String, dynamic> values,
  ) async {
    final response = await _send(
      _client.patch(
        _uri('/api/v1/calorie/profile/'),
        headers: _headers(token, json: true),
        body: jsonEncode(values),
      ),
    );
    return CalorieProfile.fromJson(jsonDecode(response.body));
  }

  Future<List<CalorieEntry>> getEntries(String token, String date) async {
    final response = await _send(
      _client.get(
        _uri('/api/v1/calorie/entries/', {'date': date}),
        headers: _headers(token),
      ),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return (body['entries'] as List<dynamic>)
        .map((item) => CalorieEntry.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<CalorieEntry> addEntry(
    String token,
    Map<String, dynamic> values,
  ) async {
    final response = await _send(
      _client.post(
        _uri('/api/v1/calorie/entries/'),
        headers: _headers(token, json: true),
        body: jsonEncode(values),
      ),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return CalorieEntry.fromJson(body['entry'] as Map<String, dynamic>);
  }

  Future<CalorieEntry> updateEntry(
    String token,
    int id,
    Map<String, dynamic> values,
  ) async {
    final response = await _send(
      _client.patch(
        _uri('/api/v1/calorie/entries/$id/'),
        headers: _headers(token, json: true),
        body: jsonEncode(values),
      ),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return CalorieEntry.fromJson(body['entry'] as Map<String, dynamic>);
  }

  Future<void> deleteEntry(String token, int id) async {
    await _send(
      _client.delete(
        _uri('/api/v1/calorie/entries/$id/'),
        headers: _headers(token),
      ),
    );
  }

  Future<CalorieSummary> getSummary(String token, String date) async {
    final response = await _send(
      _client.get(
        _uri('/api/v1/calorie/summary/', {'date': date}),
        headers: _headers(token),
      ),
    );
    return CalorieSummary.fromJson(jsonDecode(response.body));
  }

  Future<List<CalorieDayTotal>> getWeekSummary(
    String token,
    String endDate,
  ) async {
    final response = await _send(
      _client.get(
        _uri('/api/v1/calorie/summary/week/', {'end': endDate}),
        headers: _headers(token),
      ),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return (body['days'] as List<dynamic>)
        .map((item) => CalorieDayTotal.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<CalorieFood>> searchFoods(String token, String query) async {
    final response = await _send(
      _client.get(
        _uri('/api/v1/calorie/foods/search/', {'q': query, 'page': '1'}),
        headers: _headers(token),
      ),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return (body['results'] as List<dynamic>)
        .map((item) => CalorieFood.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<CalorieFood> getFoodByBarcode(String token, String code) async {
    final response = await _send(
      _client.get(
        _uri('/api/v1/calorie/foods/barcode/$code/'),
        headers: _headers(token),
      ),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return CalorieFood.fromJson(body['result'] as Map<String, dynamic>);
  }
}
