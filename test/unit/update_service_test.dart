import 'package:avalon_companion/core/update/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// The update check is the app's only outbound request, so the version
/// comparison that decides whether to offer it must be right.
void main() {
  group('version comparison', () {
    test('compares numerically rather than as text', () {
      expect(isNewerVersion('1.10.0', '1.9.0'), isTrue);
      expect(isNewerVersion('1.9.0', '1.10.0'), isFalse);
    });

    test('ignores the leading v and a build suffix', () {
      expect(normaliseVersion('v1.12.0'), '1.12.0');
      expect(isNewerVersion('v1.12.0', '1.12.0'), isFalse);
      expect(isNewerVersion('1.12.0+36', '1.12.0'), isFalse);
    });

    test('treats a missing part as zero', () {
      expect(isNewerVersion('1.12.1', '1.12'), isTrue);
      expect(isNewerVersion('1.12', '1.12.0'), isFalse);
    });

    test('a suffix after the core does not make a release newer', () {
      expect(isNewerVersion('1.12.0-beta.1', '1.12.0'), isFalse);
    });
  });
}
