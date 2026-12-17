/// A remote script source loaded from `remote_sources`, joined with its
/// address and display name from `server_addresses`.
class RemoteSource {
  static const kindStream = 'stream';

  final String addressKey;
  final String kind;
  final List<String> categories;
  final String script;
  final bool enabled;
  final DateTime? updatedAt;
  final String address;
  final String displayName;

  const RemoteSource({
    required this.addressKey,
    required this.kind,
    required this.categories,
    required this.script,
    required this.enabled,
    required this.address,
    required this.displayName,
    this.updatedAt,
  });

  /// The site's address without a trailing slash, ready to append paths to.
  String get baseUrl => address.replaceFirst(RegExp(r'/+$'), '');

  /// Normalized lowercase categories (e.g. `{'movie', 'tv'}` or `{'anime'}`).
  Set<String> get categorySet => categories
      .map((c) => c.trim().toLowerCase())
      .where((c) => c.isNotEmpty)
      .toSet();

  /// Whether this stream source only serves anime (used for Settings wording).
  bool get isAnimeOnly {
    final cats = categorySet;
    return cats.contains('anime') &&
        !cats.contains('movie') &&
        !cats.contains('tv') &&
        !cats.contains('series');
  }

  /// Parses either a joined Supabase row (`server_addresses` nested map) or a
  /// flat cached map. Returns `null` when required fields or the HTTPS URL
  /// are missing or invalid.
  static RemoteSource? tryFromRow(Object? raw) {
    if (raw is! Map) return null;
    final addressKey = raw['address_key'];
    final kind = raw['kind'];
    final script = raw['script'];
    if (addressKey is! String ||
        addressKey.trim().isEmpty ||
        kind is! String ||
        kind.trim().isEmpty ||
        script is! String ||
        script.trim().isEmpty) {
      return null;
    }

    final joined = raw['server_addresses'];
    final rawAddress = joined is Map ? joined['address'] : raw['address'];
    final rawName = joined is Map
        ? joined['display_name']
        : raw['display_name'];
    if (rawAddress is! String) return null;
    final trimmedAddress = rawAddress.trim();
    final uri = Uri.tryParse(trimmedAddress);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;

    final rawCategories = raw['categories'];
    final categories = rawCategories is Iterable
        ? rawCategories
              .whereType<String>()
              .map((c) => c.trim())
              .where((c) => c.isNotEmpty)
              .toList()
        : const <String>[];

    final enabled = raw['enabled'] is bool ? raw['enabled'] as bool : true;
    final updatedRaw = raw['updated_at'];
    final updatedAt = updatedRaw is String
        ? DateTime.tryParse(updatedRaw)
        : null;
    final displayName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : addressKey.trim();

    return RemoteSource(
      addressKey: addressKey.trim(),
      kind: kind.trim(),
      categories: categories,
      script: script,
      enabled: enabled,
      address: trimmedAddress,
      displayName: displayName,
      updatedAt: updatedAt,
    );
  }

  /// Flat representation stored in the device's offline cache.
  Map<String, dynamic> toJson() => {
    'address_key': addressKey,
    'kind': kind,
    'categories': categories,
    'script': script,
    'enabled': enabled,
    if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
    'address': address,
    'display_name': displayName,
  };
}

/// Collection of enabled remote script sources loaded from the server or cache.
class RemoteSources {
  final List<RemoteSource> items;

  const RemoteSources(this.items);

  static const empty = RemoteSources([]);

  /// Parses rows, skipping malformed entries.
  factory RemoteSources.fromRows(Iterable<Object?> rows) {
    final parsed = <RemoteSource>[];
    for (final row in rows) {
      final item = RemoteSource.tryFromRow(row);
      if (item != null) parsed.add(item);
    }
    return RemoteSources(parsed);
  }

  /// All enabled sources matching [kind].
  List<RemoteSource> enabledByKind(String kind) =>
      items.where((s) => s.enabled && s.kind == kind).toList();

  /// Looks up one source by its [addressKey] and [kind].
  RemoteSource? byKey(String addressKey, String kind) {
    for (final item in items) {
      if (item.addressKey == addressKey && item.kind == kind) return item;
    }
    return null;
  }

  List<Map<String, dynamic>> toRows() => [
    for (final item in items) item.toJson(),
  ];
}
