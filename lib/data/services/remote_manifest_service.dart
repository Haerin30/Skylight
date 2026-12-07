import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:skylight/domain/models/live_events_catalog.dart';

/// Stateless HTTP service that fetches and parses a remote SkyLight live-events JSON manifest.
class RemoteManifestService {
  RemoteManifestService({
    this._client,
    this.timeout = const Duration(seconds: 10),
    this.useIsolate = true,
  });

  http.Client? _client;
  final Duration timeout;
  final bool useIsolate;

  /// Downloads and parses [url] into a [LiveEventsCatalog].
  ///
  /// Throws a descriptive [Exception] on invalid URLs, non-200 HTTP responses,
  /// timeouts, or malformed JSON.
  Future<LiveEventsCatalog> fetchCatalog(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw ArgumentError('Manifest URL must start with http:// or https://');
    }

    final client = _client ??= http.Client();
    final response = await client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(timeout);

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to fetch live events (HTTP ${response.statusCode}).',
      );
    }

    final body = utf8.decode(response.bodyBytes);
    if (useIsolate) {
      return compute(parseLiveEventsCatalog, body);
    }
    return parseLiveEventsCatalog(body);
  }
}
