import 'dart:ffi' show Abi;
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/services/flathub_service.dart';

void main() {
  group('FlathubService architecture detection and URLs', () {
    test('maps Linux x64 and arm64 ABIs to Flatpak architectures', () {
      expect(FlathubService.detectFlatpakArch(Abi.linuxX64), 'x86_64');
      expect(FlathubService.detectFlatpakArch(Abi.linuxArm64), 'aarch64');
    });

    test('falls back to x86_64 for unsupported ABIs', () {
      expect(FlathubService.detectFlatpakArch(Abi.linuxArm), 'x86_64');
      expect(FlathubService.detectFlatpakArch(Abi.linuxRiscv64), 'x86_64');
    });

    test('builds AppStream and icon URLs for each supported architecture', () {
      expect(
        FlathubService.appStreamUrlForArch('x86_64').toString(),
        'https://dl.flathub.org/repo/appstream/x86_64/appstream.xml.gz',
      );
      expect(
        FlathubService.iconRepoBaseUrlForArch('x86_64'),
        'https://dl.flathub.org/repo/appstream/x86_64/icons/',
      );
      expect(
        FlathubService.appStreamUrlForArch('aarch64').toString(),
        'https://dl.flathub.org/repo/appstream/aarch64/appstream.xml.gz',
      );
      expect(
        FlathubService.iconRepoBaseUrlForArch('aarch64'),
        'https://dl.flathub.org/repo/appstream/aarch64/icons/',
      );
    });
  });

  group('FlathubService AppStream cache arch freshness', () {
    const lastModified = 'Mon, 14 Dec 2026 08:00:00 GMT';

    test('accepts cache when both arch and lastModified match', () {
      expect(
        FlathubService.isAppStreamCacheFresh(
          localMetaData: {'lastModified': lastModified, 'arch': 'aarch64'},
          arch: 'aarch64',
          remoteLastModified: lastModified,
        ),
        isTrue,
      );
    });

    test('invalidates cache when arch differs even if lastModified matches', () {
      expect(
        FlathubService.isAppStreamCacheFresh(
          localMetaData: {'lastModified': lastModified, 'arch': 'x86_64'},
          arch: 'aarch64',
          remoteLastModified: lastModified,
        ),
        isFalse,
      );
    });

    test('treats legacy metadata without arch as x86_64 only', () {
      expect(
        FlathubService.isAppStreamCacheFresh(
          localMetaData: {'lastModified': lastModified},
          arch: 'x86_64',
          remoteLastModified: lastModified,
        ),
        isTrue,
      );
      expect(
        FlathubService.isAppStreamCacheFresh(
          localMetaData: {'lastModified': lastModified},
          arch: 'aarch64',
          remoteLastModified: lastModified,
        ),
        isFalse,
      );
    });

    test('returns false when remoteLastModified is null', () {
      expect(
        FlathubService.isAppStreamCacheFresh(
          localMetaData: {'lastModified': lastModified, 'arch': 'x86_64'},
          arch: 'x86_64',
          remoteLastModified: null,
        ),
        isFalse,
      );
    });
  });
}
