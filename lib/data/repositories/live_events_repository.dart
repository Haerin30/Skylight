import 'package:flutter/services.dart';
import 'package:skylight/data/services/remote_manifest_service.dart';
import 'package:skylight/data/services/storage_service.dart';
import 'package:skylight/domain/models/live_events_catalog.dart';

/// Indicates whether the active catalog came from the bundled asset or a remote sync.
enum LiveEventsSource {
  bundled('Bundled'),
  remoteCached('Synced');

  const LiveEventsSource(this.label);
  final String label;
}

/// Snapshot returned by [LiveEventsRepository].
class LiveEventsSnapshot {
  const LiveEventsSnapshot({
    required this.catalog,
    required this.source,
    required this.manifestUrl,
    this.lastSyncedUtc,
  });

  final LiveEventsCatalog catalog;
  final LiveEventsSource source;
  final String manifestUrl;
  final DateTime? lastSyncedUtc;
}

/// Repository managing bundled + cached remote Seasons, Days Of, and TS presets.
class LiveEventsRepository {
  LiveEventsRepository({
    required StorageService storageService,
    RemoteManifestService? remoteService,
    Future<String> Function(String key)? assetLoader,
  }) : _storage = storageService,
       _remote = remoteService ?? RemoteManifestService(),
       _assetLoader = assetLoader ?? rootBundle.loadString;

  static const String bundledAssetPath = 'assets/data/live_events.json';
  static const String defaultManifestUrl =
      'https://raw.githubusercontent.com/Haerin30/Skylight/main/assets/data/live_events.json';

  static const _cachedCatalogKey = 'skylight_live_events_cache_v1';
  static const _syncMetaKey = 'skylight_live_events_meta_v1';

  final StorageService _storage;
  final RemoteManifestService _remote;
  final Future<String> Function(String key) _assetLoader;

  /// Loads cached remote catalog if valid; otherwise falls back to the bundled JSON asset.
  Future<LiveEventsSnapshot> loadCatalog() async {
    final meta = await _storage.readJsonMap(_syncMetaKey);
    final savedUrl = meta?['manifestUrl'] as String? ?? defaultManifestUrl;
    final lastSyncedStr = meta?['lastSyncedUtc'] as String?;
    final lastSyncedUtc = lastSyncedStr != null
        ? DateTime.tryParse(lastSyncedStr)?.toUtc()
        : null;

    final cachedJson = await _storage.readJsonMap(_cachedCatalogKey);
    if (cachedJson != null) {
      try {
        return LiveEventsSnapshot(
          catalog: LiveEventsCatalog.fromJson(cachedJson),
          source: LiveEventsSource.remoteCached,
          manifestUrl: savedUrl,
          lastSyncedUtc: lastSyncedUtc,
        );
      } catch (_) {
        // Fall back to bundled asset if cached schema is corrupt.
      }
    }

    final bundledRaw = await _assetLoader(bundledAssetPath);
    final catalog = parseLiveEventsCatalog(bundledRaw);
    return LiveEventsSnapshot(
      catalog: catalog,
      source: LiveEventsSource.bundled,
      manifestUrl: savedUrl,
      lastSyncedUtc: null,
    );
  }

  /// Persists a custom remote JSON manifest URL without forcing an immediate fetch.
  Future<void> saveManifestUrl(String url) async {
    final trimmed = url.trim().isEmpty ? defaultManifestUrl : url.trim();
    final meta =
        await _storage.readJsonMap(_syncMetaKey) ?? <String, dynamic>{};
    await _storage.writeJsonMap(_syncMetaKey, {
      ...meta,
      'manifestUrl': trimmed,
    });
  }

  /// Fetches the remote JSON manifest, caches it locally, and returns the updated snapshot.
  Future<LiveEventsSnapshot> syncFromRemote({
    String? customUrl,
    DateTime? syncedAtUtc,
  }) async {
    final meta = await _storage.readJsonMap(_syncMetaKey);
    final url = (customUrl != null && customUrl.trim().isNotEmpty)
        ? customUrl.trim()
        : (meta?['manifestUrl'] as String? ?? defaultManifestUrl);

    final catalog = await _remote.fetchCatalog(url);
    final now = (syncedAtUtc ?? DateTime.now().toUtc()).toUtc();

    await _storage.writeJsonMap(_cachedCatalogKey, catalog.toJson());
    await _storage.writeJsonMap(_syncMetaKey, {
      'manifestUrl': url,
      'lastSyncedUtc': now.toIso8601String(),
    });

    return LiveEventsSnapshot(
      catalog: catalog,
      source: LiveEventsSource.remoteCached,
      manifestUrl: url,
      lastSyncedUtc: now,
    );
  }
}
