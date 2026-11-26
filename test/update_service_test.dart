import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/src/update/update_service.dart';

void main() {
  group('AppVersion', () {
    test('mengurai tag rilis dengan dan tanpa awalan v', () {
      expect(AppVersion.tryParse('v1.3.1'), const AppVersion(1, 3, 1));
      expect(AppVersion.tryParse('1.3.1'), const AppVersion(1, 3, 1));
      expect(AppVersion.tryParse('v1.3.1+5'), const AppVersion(1, 3, 1, 5));
      expect(AppVersion.tryParse('v2.0.0+12'), const AppVersion(2, 0, 0, 12));
    });

    test('menolak tag yang bukan versi', () {
      expect(AppVersion.tryParse('latest'), isNull);
      expect(AppVersion.tryParse('v1.3'), isNull);
      expect(AppVersion.tryParse(''), isNull);
    });

    test('membandingkan angka secara numerik, bukan leksikal', () {
      expect(
        AppVersion.tryParse('1.10.0')!.isNewerThan(AppVersion.tryParse('1.9.0')!),
        isTrue,
      );
      expect(
        AppVersion.tryParse('1.3.1')!.isNewerThan(AppVersion.tryParse('1.3.0')!),
        isTrue,
      );
      expect(
        AppVersion.tryParse('1.3.1')!.isNewerThan(AppVersion.tryParse('1.3.1')!),
        isFalse,
      );
      expect(
        AppVersion.tryParse('1.3.1+5')!.isNewerThan(
          AppVersion.tryParse('1.3.1+4')!,
        ),
        isTrue,
      );
    });
  });
}
