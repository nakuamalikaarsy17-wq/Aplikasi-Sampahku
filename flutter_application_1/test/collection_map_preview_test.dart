import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sampahku_mobile/api_client.dart';
import 'package:sampahku_mobile/main.dart';

void main() {
  testWidgets('collection page remains interactive with an empty map fallback',
      (tester) async {
    final api = _FakeCollectionApi();
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MemberCollectionPage(api: api)),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Setor Sampah'), findsOneWidget);
    final dropOffPreview =
        find.byKey(const ValueKey('map-preview-Titik antar belum tersedia'));
    expect(tester.getSize(dropOffPreview).height, 144);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Jemput'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lokasi penjemputan'));
    await tester.pumpAndSettle();
    final pickupPreview =
        find.byKey(const ValueKey('map-preview-Lokasi penjemputan'));
    expect(tester.getSize(pickupPreview).height, 144);
    await tester.tap(find.text('Lokasi belum siap'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('map preview has a fixed size and opens its location', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: CollectionMapPreview(
              title: 'Titik antar',
              address: 'Lokasi pengumpulan',
              coordinates: '-6.2, 106.8',
              onTap: () => opened = true,
            ),
          ),
        ),
      ),
    );

    final preview = find.byKey(const ValueKey('map-preview-Titik antar'));
    expect(tester.getSize(preview).height, 144);
    await tester.tap(find.text('Buka peta / navigasi'));
    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('map preview without coordinates remains bounded and safe', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: CollectionMapPreview(
              title: 'Lokasi penjemputan',
              address: '',
              coordinates: null,
            ),
          ),
        ),
      ),
    );

    final preview =
        find.byKey(const ValueKey('map-preview-Lokasi penjemputan'));
    expect(tester.getSize(preview).height, 144);
    await tester.tap(find.text('Lokasi belum siap'));
    expect(tester.takeException(), isNull);
  });
}

class _FakeCollectionApi implements CollectionApi {
  @override
  Future<Map<String, dynamic>> getCollections() async => {
        'waste_types': [
          {'id': 1, 'name': 'Plastik', 'price_per_kg': '2500.00'},
        ],
        'collection_points': <Object>[],
        'collections': <Object>[],
      };

  @override
  Future<Map<String, dynamic>> createCollection({
    required int wasteTypeId,
    required String method,
    required String weightKg,
    int? collectionPointId,
    String? address,
    String? latitude,
    String? longitude,
    String? scheduledAt,
    String? notes,
  }) async =>
      {'transaction_code': 'TEST'};
}
