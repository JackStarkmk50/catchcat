import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/app_constants.dart';
import '../shared/models/cat_figurine.dart';
import '../shared/models/user_profile.dart';

/// Convex HTTP API client
/// Convex exposes mutations/queries/actions via HTTP:
///   POST {convexUrl}/api/mutation  → { path, args }
///   POST {convexUrl}/api/query     → { path, args }
class ConvexService {
  final String _baseUrl;
  String? _authToken;

  ConvexService({String? baseUrl}) : _baseUrl = baseUrl ?? AppConstants.convexUrl;

  void setAuthToken(String token) => _authToken = token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_authToken != null) 'Authorization': 'Bearer $_authToken',
      };

  Future<dynamic> _mutation(String path, Map<String, dynamic> args) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/api/mutation'),
      headers: _headers,
      body: jsonEncode({'path': path, 'args': args}),
    );
    if (res.statusCode != 200) throw Exception('Mutation failed: ${res.body}');
    return jsonDecode(res.body)['value'];
  }

  Future<dynamic> _query(String path, Map<String, dynamic> args) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/api/query'),
      headers: _headers,
      body: jsonEncode({'path': path, 'args': args}),
    );
    if (res.statusCode != 200) throw Exception('Query failed: ${res.body}');
    return jsonDecode(res.body)['value'];
  }

  // ── User ──────────────────────────────────────────────────
  Future<UserProfile?> getProfile(String userId) async {
    final data = await _query('users:getProfile', {'userId': userId});
    if (data == null) return null;
    return UserProfile(
      id: data['_id'],
      username: data['username'],
      level: data['level'] ?? 1,
      xp: data['xp'] ?? 0,
      cans: data['cans'] ?? 10,
      totalCaught: data['totalCaught'] ?? 0,
      isPro: data['isPro'] ?? false,
    );
  }

  Future<void> createProfile(String username) async {
    await _mutation('users:createProfile', {'username': username});
  }

  Future<void> spendCan(String userId) async {
    await _mutation('users:spendCan', {'userId': userId});
  }

  // ── Collection ────────────────────────────────────────────
  Future<String> saveCatch(CatFigurine figurine) async {
    final convexId = await _mutation('catches:create', figurine.toJson());
    return convexId as String;
  }

  Future<List<Map<String, dynamic>>> getNearbySpawns({
    required double lat,
    required double lng,
    double radiusMeters = AppConstants.spawnRadiusMeters,
  }) async {
    final data = await _query('spawns:getNearby', {
      'lat': lat,
      'lng': lng,
      'radius': radiusMeters,
    });
    return List<Map<String, dynamic>>.from(data ?? []);
  }

  Future<List<Map<String, dynamic>>> getCollection(String userId) async {
    final data = await _query('catches:getByUser', {'userId': userId});
    return List<Map<String, dynamic>>.from(data ?? []);
  }

  // ── Social ────────────────────────────────────────────────
  Future<void> addFriend(String myId, String friendUsername) async {
    await _mutation('friends:add', {'userId': myId, 'friendUsername': friendUsername});
  }

  Future<List<Map<String, dynamic>>> getFriends(String userId) async {
    final data = await _query('friends:list', {'userId': userId});
    return List<Map<String, dynamic>>.from(data ?? []);
  }

  // ── Leaderboard ───────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getLeaderboard() async {
    final data = await _query('leaderboard:global', {});
    return List<Map<String, dynamic>>.from(data ?? []);
  }
}

final convexService = ConvexService();
