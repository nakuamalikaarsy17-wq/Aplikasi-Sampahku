import 'package:flutter_test/flutter_test.dart';
import 'package:sampahku_mobile/main.dart';

void main() {
  group('collection workflow', () {
    test('drop-off requires arrival confirmation before completion', () {
      expect(nextCollectionStatus('antar', 'menunggu'), 'tiba_di_lokasi');
      expect(nextCollectionStatus('antar', 'tiba_di_lokasi'), 'selesai');
      expect(nextCollectionStatus('antar', 'dijadwalkan'), isNull);
    });

    test('pickup advances through scheduling, travel, and arrival', () {
      expect(nextCollectionStatus('jemput', 'menunggu'), 'dijadwalkan');
      expect(
        nextCollectionStatus('jemput', 'dijadwalkan'),
        'dalam_perjalanan',
      );
      expect(
        nextCollectionStatus('jemput', 'dalam_perjalanan'),
        'tiba_di_lokasi',
      );
      expect(nextCollectionStatus('jemput', 'tiba_di_lokasi'), 'selesai');
    });

    test('completed and rejected collections have no next transition', () {
      expect(nextCollectionStatus('antar', 'selesai'), isNull);
      expect(nextCollectionStatus('jemput', 'ditolak'), isNull);
    });
  });

  test('money formatter handles decimal values returned by MySQL', () {
    expect(formatMoney('9000.00'), 'Rp 9.000');
  });
}
