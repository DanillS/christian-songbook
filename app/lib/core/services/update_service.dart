/// In-app release check backed by the public GitHub Releases API.
///
/// The check is intentionally lightweight: it runs at most once per day, keeps
/// the last successful answer in shared preferences and never blocks startup.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kRepository = 'DanillS/christian-songbook';
const String kReleasesUrl =
    'https://api.github.com/repos/$kRepository/releases/latest';

class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.url,
    required this.name,
    required this.notes,
    this.publishedAt,
  });

  final String version;
  final String url;
  final String name;
  final String notes;
  final DateTime? publishedAt;

  Map<String, Object?> toJson() => {
        'version': version,
        'url': url,
        'name': name,
        'notes': notes,
        'published_at': publishedAt?.toIso8601String(),
      };

  static ReleaseInfo? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final version = raw['version'];
    final url = raw['url'];
    if (version is! String || url is! String) return null;
    return ReleaseInfo(
      version: version,
      url: url,
      name: (raw['name'] as String?) ?? version,
      notes: (raw['notes'] as String?) ?? '',
      publishedAt: DateTime.tryParse((raw['published_at'] as String?) ?? ''),
    );
  }
}

class UpdateCheck {
  const UpdateCheck({
    required this.currentVersion,
    required this.checkedAt,
    this.release,
    this.error,
  });

  final String currentVersion;
  final DateTime checkedAt;
  final ReleaseInfo? release;
  final String? error;

  bool get hasUpdate =>
      release != null && compareVersions(release!.version, currentVersion) > 0;

  UpdateCheck copyWith({ReleaseInfo? release, String? error}) => UpdateCheck(
        currentVersion: currentVersion,
        checkedAt: checkedAt,
        release: release ?? this.release,
        error: error ?? this.error,
      );
}

/// Semver-ish comparison that tolerates `v` prefixes, build metadata and
/// missing components (`0.6` vs `0.6.0`).
int compareVersions(String a, String b) {
  List<int> parts(String value) {
    final cleaned = value
        .trim()
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split('+')
        .first
        .split('-')
        .first;
    return cleaned
        .split('.')
        .map((part) => int.tryParse(RegExp(r'^\d+').stringMatch(part) ?? '') ?? 0)
        .toList();
  }

  final left = parts(a);
  final right = parts(b);
  final length = left.length > right.length ? left.length : right.length;
  for (var i = 0; i < length; i++) {
    final l = i < left.length ? left[i] : 0;
    final r = i < right.length ? right[i] : 0;
    if (l != r) return l.compareTo(r);
  }
  return 0;
}

class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  static const String _cacheKey = 'update_check_v1';
  static const String _dismissedKey = 'dismissed_update_version';
  static const Duration _cacheTtl = Duration(hours: 20);

  final http.Client _client;

  Future<String> currentVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  Future<UpdateCheck> check({bool force = false}) async {
    final current = await currentVersion();
    final prefs = await SharedPreferences.getInstance();
    final cached = _readCache(prefs, current);
    if (!force &&
        cached != null &&
        DateTime.now().difference(cached.checkedAt) < _cacheTtl) {
      return cached;
    }

    try {
      final response = await _client.get(
        Uri.parse(kReleasesUrl),
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'christian-songbook-app',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final tag = (decoded['tag_name'] as String?) ?? '';
          final release = ReleaseInfo(
            version: tag.replaceFirst(RegExp(r'^[vV]'), ''),
            url: (decoded['html_url'] as String?) ?? '',
            name: (decoded['name'] as String?) ?? tag,
            notes: (decoded['body'] as String?) ?? '',
            publishedAt:
                DateTime.tryParse((decoded['published_at'] as String?) ?? ''),
          );
          final result = UpdateCheck(
            currentVersion: current,
            checkedAt: DateTime.now(),
            release: release,
          );
          await _writeCache(prefs, result);
          return result;
        }
      }
      return UpdateCheck(
        currentVersion: current,
        checkedAt: DateTime.now(),
        release: cached?.release,
        error: response.statusCode == 404 ? 'no releases' : 'HTTP ${response.statusCode}',
      );
    } on Object catch (error) {
      return UpdateCheck(
        currentVersion: current,
        checkedAt: DateTime.now(),
        release: cached?.release,
        error: '$error',
      );
    }
  }

  UpdateCheck? _readCache(SharedPreferences prefs, String current) {
    final raw = prefs.getString(_cacheKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final checkedAt = DateTime.tryParse((decoded['checked_at'] as String?) ?? '');
      if (checkedAt == null) return null;
      return UpdateCheck(
        currentVersion: current,
        checkedAt: checkedAt,
        release: ReleaseInfo.fromJson(decoded['release']),
      );
    } on FormatException {
      return null;
    }
  }

  Future<void> _writeCache(SharedPreferences prefs, UpdateCheck check) async {
    await prefs.setString(
      _cacheKey,
      jsonEncode({
        'checked_at': check.checkedAt.toIso8601String(),
        'release': check.release?.toJson(),
      }),
    );
  }

  Future<bool> isDismissed(String version) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_dismissedKey) == version;
  }

  Future<void> dismiss(String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dismissedKey, version);
  }
}
