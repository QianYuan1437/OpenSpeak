import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// In Windows builds the data root follows the executable, never the
/// working directory. Other platforms keep their OS-provided locations.
class AppStorage {
  AppStorage._(this.root, this._values);

  final Directory root;
  final Map<String, dynamic> _values;
  static AppStorage? windows;
  static const fileName = 'shared_preferences.json';
  String get ollamaDir => p.join(root.path, 'Ollama');

  static Future<AppStorage> open(String executable) async {
    final dir = Directory(p.join(p.dirname(executable), 'profile'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, fileName));
    final values = await file.exists()
        ? jsonDecode(await file.readAsString()) as Map<String, dynamic>
        : <String, dynamic>{};
    return AppStorage._(dir, values);
  }

  // Preserve the legacy JSON keys, including settings from newer builds.
  // Serialize writes so history and a simultaneous settings change cannot
  // overwrite each other. Replace only after the new file has been flushed.
  Future<void> _pending = Future.value();
  Future<void> _write(String key, String value) {
    _values['flutter.$key'] = value;
    final save = _pending.then((_) async {
      final file = p.join(root.path, fileName);
      final temp = File('$file.tmp');
      await temp.writeAsString(jsonEncode(_values), flush: true);
      await temp.rename(file);
    });
    _pending = save.catchError((Object _) {});
    return save;
  }

  static Future<String?> read(String key) async {
    final store = windows;
    if (store != null) return store._values['flutter.$key'] as String?;
    return (await SharedPreferences.getInstance()).getString(key);
  }

  static Future<void> write(String key, String value) async {
    final store = windows;
    if (store != null) return store._write(key, value);
    await (await SharedPreferences.getInstance()).setString(key, value);
  }
}

Future<Directory> appStorage() async => AppStorage.windows?.root ?? await getApplicationSupportDirectory();
