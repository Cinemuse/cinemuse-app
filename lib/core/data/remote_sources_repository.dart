import 'dart:convert';

import 'package:cinemuse_app/core/data/remote_source_model.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/error/supabase_failure.dart';
import 'package:cinemuse_app/core/services/system/supabase_service.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final remoteSourcesRepositoryProvider = Provider<RemoteSourcesRepository>((
  ref,
) {
  return RemoteSourcesRepository(ref.watch(supabaseClientProvider));
});

/// Enabled remote source scripts, downloaded once per session.
///
/// Kept alive only after a successful load so a failure retries on next use.
final remoteSourcesProvider = FutureProvider.autoDispose<RemoteSources>((
  ref,
) async {
  final link = ref.keepAlive();
  try {
    return await ref.watch(remoteSourcesRepositoryProvider).load();
  } catch (_) {
    link.close();
    rethrow;
  }
});

/// Reads `remote_sources` joined with `server_addresses` and caches a local
/// copy for offline starts. Signed-in users read it.
class RemoteSourcesRepository {
  static const _logTag = 'RemoteSourcesRepository';
  static const _savedCopyKey = 'remote_sources';

  final SupabaseClient _client;

  RemoteSourcesRepository(this._client);

  /// Loads enabled scripts from Supabase, saving a device copy; falls back to
  /// the saved copy when the server cannot be reached.
  Future<RemoteSources> load() async {
    try {
      final sources = await fetchFromServer();
      await _saveCopy(sources);
      return sources;
    } on AppFailure catch (e) {
      final copy = await _readCopy();
      if (copy == null) rethrow;
      AppLogger.warn(
        _logTag,
        'Remote sources not read, using the saved copy',
        error: e,
      );
      return copy;
    }
  }

  /// Fetches enabled remote sources directly from Supabase.
  Future<RemoteSources> fetchFromServer() async {
    final rows = await _client
        .from('remote_sources')
        .select(
          'address_key, kind, categories, script, enabled, updated_at, '
          'server_addresses(address, display_name)',
        )
        .eq('enabled', true)
        .order('address_key')
        .withAppFailure();
    return RemoteSources.fromRows(rows);
  }

  Future<void> _saveCopy(RemoteSources sources) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_savedCopyKey, jsonEncode(sources.toRows()));
    } catch (e) {
      AppLogger.warn(_logTag, 'Remote sources not saved on device', error: e);
    }
  }

  Future<RemoteSources?> _readCopy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_savedCopyKey);
      if (saved == null) return null;
      return RemoteSources.fromRows(jsonDecode(saved) as List);
    } catch (e) {
      AppLogger.warn(_logTag, 'Saved remote sources unreadable', error: e);
      return null;
    }
  }
}
