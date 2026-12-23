import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/screens/installed_app_details_dialog.dart';
import 'package:flatbag/services/flatpak_service.dart';
import 'package:flatbag/services/installed_metadata_service.dart';
import 'package:flatbag/state/home_state.dart';

class _InMemoryMetadataService extends InstalledMetadataService {
  Map<String, InstalledAppMetadata> records = {};

  @override
  Future<Map<String, InstalledAppMetadata>> loadAll() async => Map.of(records);

  @override
  Future<void> saveRecord(String appId, InstalledAppMetadata metadata) async {
    records[appId] = metadata;
  }

  @override
  Future<void> removeRecord(String appId) async {
    records.remove(appId);
  }
}

class _FakeFlatpakService extends FlatpakService {
  final List<FlatpakApp> apps;
  _FakeFlatpakService(this.apps);

  @override
  Future<List<FlatpakApp>> getInstalledApps() async => List.of(apps);
}

FlatpakApp _makeApp({
  required String id,
  required String version,
  DateTime? releaseDate,
  String? downloadSize,
}) {
  return FlatpakApp(
    name: 'Test App',
    description: 'Sample description',
    application: id,
    version: version,
    branch: 'stable',
    arch: 'x86_64',
    runtime: 'org.gnome.Platform',
    origin: 'flathub',
    installation: 'user',
    ref: 'app/$id/x86_64/stable',
    active: 'abc123',
    latest: 'abc123',
    size: '120 MB',
    installDate: DateTime(2026, 12, 10),
    releaseDate: releaseDate,
    downloadSize: downloadSize,
    permissions: const [],
    categories: const ['Utility'],
    keywords: const [],
  );
}

void main() {
  group('InstalledAppMetadata', () {
    test('round-trips JSON and detects empty entries', () {
      const empty = InstalledAppMetadata();
      expect(empty.isEmpty, isTrue);

      final meta = InstalledAppMetadata(
        version: '2.4.0',
        releaseDate: DateTime.utc(2026, 11, 25),
        downloadSize: '45.2 MB',
      );
      expect(meta.isEmpty, isFalse);

      final decoded = InstalledAppMetadata.fromJson(meta.toJson());
      expect(decoded.version, '2.4.0');
      expect(decoded.releaseDate, DateTime.utc(2026, 11, 25));
      expect(decoded.downloadSize, '45.2 MB');
    });
  });

  group('HomeState metadata merging', () {
    test('merges matching stored metadata and skips mismatched versions', () async {
      final metaService = _InMemoryMetadataService()
        ..records = {
          'org.example.Match': InstalledAppMetadata(
            version: '1.5.0',
            releaseDate: DateTime.utc(2026, 12, 1),
            downloadSize: '33.4 MB',
          ),
          'org.example.Stale': InstalledAppMetadata(
            version: '1.0.0',
            releaseDate: DateTime.utc(2025, 1, 1),
            downloadSize: '10.0 MB',
          ),
        };
      final flatpakService = _FakeFlatpakService([
        _makeApp(id: 'org.example.Match', version: '1.5.0'),
        _makeApp(id: 'org.example.Stale', version: '2.0.0'),
      ]);

      final state = HomeState(
        flatpakService: flatpakService,
        installedMetadataService: metaService,
      );
      addTearDown(state.dispose);

      await state.fetchFlatpakList();

      final matched = state.flatpakInstalledApps.firstWhere((a) => a.application == 'org.example.Match');
      final stale = state.flatpakInstalledApps.firstWhere((a) => a.application == 'org.example.Stale');

      expect(matched.releaseDate, DateTime.utc(2026, 12, 1));
      expect(matched.downloadSize, '33.4 MB');
      expect(stale.releaseDate, isNull);
      expect(stale.downloadSize, isNull);
    });
  });

  group('InstalledAppDetailsDialog', () {
    testWidgets('shows Download Size and Release Date when present', (tester) async {
      final app = _makeApp(
        id: 'org.example.Details',
        version: '1.5.0',
        releaseDate: DateTime(2026, 12, 5),
        downloadSize: '42.8 MB',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: InstalledAppDetailsDialog(app: app)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Download Size:'), findsOneWidget);
      expect(find.text('42.8 MB'), findsOneWidget);
      expect(find.text('Release Date:'), findsOneWidget);
      expect(find.text('2026-12-05'), findsOneWidget);
    });

    testWidgets('omits Download Size and Release Date when absent', (tester) async {
      final app = _makeApp(id: 'org.example.Plain', version: '1.0.0');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: InstalledAppDetailsDialog(app: app)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Download Size:'), findsNothing);
      expect(find.text('Release Date:'), findsNothing);
    });
  });
}
