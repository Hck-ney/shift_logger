import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/shift_record.dart';
import 'storage_access.dart';

/// Keeps every day's form in ONE JSON file:
///
/// { "app": "shiftlog", "version": 1, "records": [ {day 1}, {day 2}, ... ] }
///
/// Where the file lives:
///  * Storage access granted -> Documents/ShiftLog/shiftlog_records.json
///    (public folder: survives uninstall, and is read again after reinstall)
///  * Not granted yet        -> the app's private folder (lost on uninstall).
///    Once access is granted, that private file is merged into the public one.
///
/// [upsert] adds a new day to the end, or replaces that day's entry if it
/// already exists (a draft becoming submitted). Other days are never touched.
class ShiftRecordStore {
  ShiftRecordStore({this.fileName = 'shiftlog_records.json'});

  final String fileName;

  // Writes run one after another so two quick saves can't overwrite each other.
  Future<void> _queue = Future<void>.value();

  // ---- access ----

  /// True on Android when the user still needs to allow file access.
  Future<bool> get needsPublicAccess async =>
      StorageAccess.isSupported && !await StorageAccess.hasAccess();

  Future<bool> requestPublicAccess() => StorageAccess.request();

  // ---- locations ----

  Future<File> _privateFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$fileName');
  }

  Future<File> _publicFile() async {
    final dir = Directory(StorageAccess.publicDirPath);
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/$fileName');
  }

  /// The file used right now. When public access is available, anything
  /// saved earlier in the private file is merged in first.
  Future<File> _activeFile() async {
    if (!await StorageAccess.hasAccess()) return _privateFile();
    final pub = await _publicFile();
    await _mergePrivateInto(pub);
    return pub;
  }

  /// Full path of the file currently in use.
  Future<String> filePath() async => (await _activeFile()).path;

  Future<void> _mergePrivateInto(File pub) async {
    final priv = await _privateFile();
    if (!await priv.exists()) return;

    final byId = {for (final r in await _readFile(pub)) r.id: r};
    for (final r in await _readFile(priv)) {
      final current = byId[r.id];
      if (current == null || r.updatedAt.isAfter(current.updatedAt)) {
        byId[r.id] = r;
      }
    }
    await _writeFile(pub, byId.values.toList());
    await priv.rename('${priv.path}.migrated');
  }

  // ---- reading / writing ----

  /// All records, oldest day first.
  Future<List<ShiftRecord>> readAll() async => _readFile(await _activeFile());

  Future<ShiftRecord?> find(String id) async {
    for (final r in await readAll()) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Appends [record], or replaces the existing entry with the same id.
  Future<void> upsert(ShiftRecord record) => _enqueue(() async {
        final file = await _activeFile();
        final all = await _readFile(file);
        final i = all.indexWhere((r) => r.id == record.id);
        if (i >= 0) {
          all[i] = record;
        } else {
          all.add(record);
        }
        await _writeFile(file, all);
      });

  Future<List<ShiftRecord>> _readFile(File file) async {
    if (!await file.exists()) return [];
    try {
      final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return [
        for (final r in (json['records'] as List? ?? const []))
          ShiftRecord.fromJson(r as Map<String, dynamic>),
      ];
    } catch (_) {
      // Keep the unreadable file instead of overwriting it with an empty one.
      await file.rename('${file.path}.corrupt');
      return [];
    }
  }

  Future<void> _writeFile(File file, List<ShiftRecord> records) async {
    records.sort((a, b) => a.date.compareTo(b.date));
    final payload = {
      'app': 'shiftlog',
      'version': 1,
      'records': [for (final r in records) r.toJson()],
    };
    // Write to a temp file, then rename: a crash mid-write can't corrupt
    // the real file.
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
      flush: true,
    );
    await tmp.rename(file.path);
  }

  Future<T> _enqueue<T>(Future<T> Function() task) {
    final next = _queue.then((_) => task());
    _queue = next.then<void>((_) {}, onError: (_) {});
    return next;
  }
}
