import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openspeak/core/ollama.dart';
import 'package:openspeak/core/settings.dart';
import 'package:openspeak/core/storage.dart';
import 'package:path/path.dart' as p;

void main() {
  test('the executable owns its profile, including legacy history and managed weights', () async {
    final tmp = await Directory.systemTemp.createTemp('openspeak_storage');
    addTearDown(() async {
      AppStorage.windows = null;
      await tmp.delete(recursive: true);
    });
    final exe = p.join(tmp.path, '自选路径', 'openspeak.exe');
    final root = p.join(p.dirname(exe), 'profile');
    final file = File(p.join(root, 'shared_preferences.json'));
    await file.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'flutter.openspeak.settings.v1': jsonEncode({'modelId': 'sense-voice-fp32'}),
        'flutter.openspeak.history.v1': '[]',
        'other': 123,
      }),
    );
    AppStorage.windows = await AppStorage.open(exe);
    expect((await appStorage()).path, root);
    expect(OllamaManager.defaultDir, p.join(root, 'Ollama'));
    final settings = Settings();
    await settings.load();
    expect(settings.modelId, 'sense-voice-fp32');
    expect(settings.minimizeToTray, isFalse);
    await Future.wait([
      settings.update((s) {
        s.useGpu = true;
        s.minimizeToTray = true;
      }),
      AppStorage.write('openspeak.history.v1', '[1]'),
    ]);
    AppStorage.windows = await AppStorage.open(exe);
    final reloaded = Settings();
    await reloaded.load();
    expect(reloaded.useGpu, isTrue);
    expect(reloaded.minimizeToTray, isTrue);
    expect(await AppStorage.read('openspeak.history.v1'), '[1]');
    expect(jsonDecode(await file.readAsString())['other'], 123);
    expect(File('${file.path}.tmp').existsSync(), isFalse);
    final second = p.join(tmp.path, 'second', 'openspeak.exe');
    AppStorage.windows = await AppStorage.open(second);
    expect(await AppStorage.read('openspeak.history.v1'), isNull);
  });
}
