import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

List<String> _extractFinishArgs(String yamlContent) {
  final lines = yamlContent.split('\n');
  final args = <String>[];
  bool inFinishArgs = false;
  for (final raw in lines) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    if (trimmed == 'finish-args:') {
      inFinishArgs = true;
      continue;
    }
    if (inFinishArgs) {
      if (!raw.startsWith(' ') && !raw.startsWith('\t')) break;
      if (trimmed.startsWith('- ')) {
        args.add(trimmed.substring(2).trim());
      }
    }
  }
  return args;
}

void main() {
  group('Flatpak packaging manifests and metadata consistency', () {
    test('source and local manifests share identical app ID, GNOME 50 runtime, and minimal sandbox finish-args', () {
      final sourceManifest = File('flatpak/io.github.undarbiko.flatbag.yml');
      final localManifest = File('flatpak/io.github.undarbiko.flatbag.local.yml');

      expect(sourceManifest.existsSync(), isTrue);
      expect(localManifest.existsSync(), isTrue);

      final sourceText = sourceManifest.readAsStringSync();
      final localText = localManifest.readAsStringSync();

      for (final text in [sourceText, localText]) {
        expect(text, contains('id: io.github.undarbiko.flatbag'));
        expect(text, contains('runtime: org.gnome.Platform'));
        expect(text, contains("runtime-version: '50'"));
        expect(text, contains('sdk: org.gnome.Sdk'));
        expect(text, contains('command: flatbag'));
        expect(text, contains('x86_64'));
        expect(text, contains('aarch64'));
      }

      final sourceFinishArgs = _extractFinishArgs(sourceText);
      final localFinishArgs = _extractFinishArgs(localText);

      expect(sourceFinishArgs, equals(localFinishArgs));
      expect(
        sourceFinishArgs,
        containsAll([
          '--share=ipc',
          '--socket=fallback-x11',
          '--socket=wayland',
          '--device=dri',
          '--share=network',
          '--talk-name=org.freedesktop.Flatpak',
          '--filesystem=/var/lib/flatpak:ro',
          '--filesystem=xdg-data/flatpak:ro',
        ]),
      );

      // Ensure no overly broad filesystem permissions are requested.
      expect(sourceFinishArgs.any((arg) => arg.contains('--filesystem=host')), isFalse);
      expect(sourceFinishArgs.any((arg) => arg.contains('--filesystem=home')), isFalse);
    });

    test('desktop entry, AppStream MetaInfo, and CMakeLists agree on application ID and files', () {
      final desktop = File('linux/runner/resources/io.github.undarbiko.flatbag.desktop');
      final metainfo = File('linux/runner/resources/io.github.undarbiko.flatbag.metainfo.xml');
      final legacyDesktop = File('linux/runner/resources/com.example.flatbag.desktop');
      final cmake = File('linux/CMakeLists.txt');

      expect(desktop.existsSync(), isTrue);
      expect(metainfo.existsSync(), isTrue);
      expect(legacyDesktop.existsSync(), isFalse);

      expect(desktop.readAsStringSync(), contains('Icon=io.github.undarbiko.flatbag'));
      expect(desktop.readAsStringSync(), contains('StartupWMClass=io.github.undarbiko.flatbag'));
      expect(metainfo.readAsStringSync(), contains('<id>io.github.undarbiko.flatbag</id>'));
      expect(
        metainfo.readAsStringSync(),
        contains('<launchable type="desktop-id">io.github.undarbiko.flatbag.desktop</launchable>'),
      );
      expect(cmake.readAsStringSync(), contains('set(APPLICATION_ID "io.github.undarbiko.flatbag")'));
      expect(cmake.readAsStringSync(), contains('share/metainfo'));
    });
  });
}
