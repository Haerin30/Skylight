import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skylight/data/repositories/live_events_repository.dart';
import 'package:skylight/data/repositories/planner_repository.dart';
import 'package:skylight/data/services/remote_manifest_service.dart';
import 'package:skylight/data/services/storage_service.dart';
import 'package:skylight/domain/models/live_events_catalog.dart';
import 'package:skylight/ui/features/planner/view_models/planner_view_model.dart';

void main() {
  late String bundledJson;

  setUpAll(() {
    bundledJson = File('assets/data/live_events.json').readAsStringSync();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LiveEventsCatalog & bundled manifest', () {
    test(
      'parses bundled live_events.json with seasons, daysOf, and TS trees',
      () {
        final catalog = parseLiveEventsCatalog(bundledJson);

        expect(catalog.schemaVersion, 1);
        expect(catalog.seasons, isNotEmpty);
        expect(catalog.daysOfEvents, isNotEmpty);
        expect(catalog.travelingSpiritPresets.length, greaterThanOrEqualTo(4));

        final dec7 = DateTime.utc(2026, 12, 7, 12, 0);
        final activeSeason = catalog.activeSeasonAt(dec7);
        expect(activeSeason, isNotNull);
        expect(activeSeason!.name, 'Season of Starlight');
        expect(activeSeason.progressAt(dec7), inInclusiveRange(0.0, 1.0));

        final featured = catalog.featuredSpirit;
        expect(featured, isNotNull);
        expect(featured!.spiritName, 'Dancing Performer');
        expect(featured.totalCandles, greaterThan(200));
        expect(featured.totalAscended, 2);
      },
    );
  });

  group('LiveEventsRepository', () {
    test(
      'loads bundled catalog initially and caches remote sync response',
      () async {
        final storage = StorageService();
        final remoteJson = bundledJson.replaceFirst(
          'Season of Starlight',
          'Season of Radiance Remote',
        );

        final mockClient = MockClient((request) async {
          expect(request.headers['Accept'], 'application/json');
          return http.Response(
            remoteJson,
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final repo = LiveEventsRepository(
          storageService: storage,
          remoteService: RemoteManifestService(
            client: mockClient,
            useIsolate: false,
          ),
          assetLoader: (_) async => bundledJson,
        );

        // Initial load comes from bundled asset.
        final initial = await repo.loadCatalog();
        expect(initial.source, LiveEventsSource.bundled);
        expect(initial.catalog.seasons.first.name, 'Season of Starlight');

        // Remote sync fetches, parses, and caches locally.
        final synced = await repo.syncFromRemote(
          customUrl: 'https://example.com/live_events.json',
          syncedAtUtc: DateTime.utc(2026, 12, 7, 10, 0),
        );
        expect(synced.source, LiveEventsSource.remoteCached);
        expect(synced.catalog.seasons.first.name, 'Season of Radiance Remote');
        expect(synced.lastSyncedUtc, DateTime.utc(2026, 12, 7, 10, 0));

        // Subsequent load uses cached remote catalog.
        final reloaded = await repo.loadCatalog();
        expect(reloaded.source, LiveEventsSource.remoteCached);
        expect(
          reloaded.catalog.seasons.first.name,
          'Season of Radiance Remote',
        );
        expect(reloaded.manifestUrl, 'https://example.com/live_events.json');
      },
    );

    test(
      'throws descriptive error on non-200 HTTP response or bad URL',
      () async {
        final storage = StorageService();
        final mockClient = MockClient(
          (_) async => http.Response('Not Found', 404),
        );
        final repo = LiveEventsRepository(
          storageService: storage,
          remoteService: RemoteManifestService(
            client: mockClient,
            useIsolate: false,
          ),
          assetLoader: (_) async => bundledJson,
        );

        await expectLater(
          () => repo.syncFromRemote(customUrl: 'ftp://invalid.url/file.json'),
          throwsArgumentError,
        );
        await expectLater(
          () => repo.syncFromRemote(
            customUrl: 'https://example.com/missing.json',
          ),
          throwsException,
        );
      },
    );
  });

  group('PlannerViewModel TS tree import', () {
    test(
      'imports selected TS nodes once and skips duplicate imports',
      () async {
        final storage = StorageService();
        final catalog = parseLiveEventsCatalog(bundledJson);
        final spirit = catalog.featuredSpirit!;
        final vm = PlannerViewModel(
          repository: PlannerRepository(storageService: storage),
          clock: () => DateTime.utc(2026, 12, 7),
        );
        await vm.load();
        final beforeCount = vm.items.length;

        final selected = {'base_blessings', 'cape'};
        final firstAdded = await vm.importSpiritNodes(
          spirit: spirit,
          selectedNodeIds: selected,
        );
        expect(firstAdded, 2);
        expect(vm.items.length, beforeCount + 2);

        // Second import of the same nodes should be deduplicated.
        final secondAdded = await vm.importSpiritNodes(
          spirit: spirit,
          selectedNodeIds: selected,
        );
        expect(secondAdded, 0);
        expect(vm.items.length, beforeCount + 2);
      },
    );
  });
}
