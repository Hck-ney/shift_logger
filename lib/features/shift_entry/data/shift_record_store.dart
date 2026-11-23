import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/shift_record.dart';
import '../../profile/domain/user_profile.dart';

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ImportResult {
  const ImportResult({required this.total, required this.changed});

  /// Days found in the backup file.
  final int total;

  /// Days that were added or replaced with a newer version.
  final int changed;
}

/// Keeps every day's form in ONE JSON file in the app's private folder:
///
/// { "app": "shiftlog", "version": 1, "records": [ {day 1}, {day 2}, ... ] }
///
/// [upsert] adds a new day to the end, or replaces that day's entry if it
/// already exists (a draft becoming submitted). Other days are never touched.
///
/// This is a shared instance (one queue for all writes).
class ShiftRecordStore {
  ShiftRecordStore._() : _dir = null;

  /// A store that keeps its file in [dir] instead of the app folder.
  /// For tests only.
  @visibleForTesting
  ShiftRecordStore.forTesting(Directory dir) : _dir = dir;

  static final ShiftRecordStore _shared = ShiftRecordStore._();

  factory ShiftRecordStore() => _shared;

  final Directory? _dir;

  static const fileName = 'shiftlog_records.json';

  /// Increases after ANY change to the records (save, edit, restore),
  /// so lists such as History can refresh themselves.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// Increases when records change from outside the Shift Entry form
  /// (a restored backup, or an edit made in History), so that form reloads.
  final ValueNotifier<int> importedRevision = ValueNotifier<int>(0);

  File? _file;
  Future<void> _queue = Future<void>.value();

  Future<File> _resolve() async {
    if (_file != null) return _file!;
    final dir = _dir ?? await getApplicationDocumentsDirectory();
    return _file = File('${dir.path}/$fileName');
  }

  /// All records, oldest day first.
  Future<List<ShiftRecord>> readAll() async {
    final file = await _resolve();
    if (!await file.exists()) return [];
    try {
      final json = jsonDecode(await file.readAsString()) as Map<String,
          dynamic>;
      return _recordsFrom(json);
    } catch (_) {
      // Keep the unreadable file instead of overwriting it with an empty one.
      await file.rename('${file.path}.corrupt');
      return [];
    }
  }

  Future<ShiftRecord?> find(String id) async {
    for (final r in await readAll()) {
      if (r.id == id) return r;
    }
    return null;
  }

  Future<Map<String, dynamic>?> _readJson() async {
    final file = await _resolve();
    if (!await file.exists()) return null;
    try {
      return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<UserProfile> readProfile() async {
    final raw = (await _readJson())?['profile'];
    return raw is Map<String, dynamic>
        ? UserProfile.fromJson(raw)
        : const UserProfile();
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _enqueue(() async {
      await _write(await readAll(), profile: profile.toJson());
    });
    revision.value++;
  }

  /// Appends [record], or replaces the existing entry with the same id.
  /// Pass [external] = true when the change is made outside the Shift Entry
  /// form (e.g. History), so the form reloads.
  Future<void> upsert(ShiftRecord record, {bool external = false}) async {
    await _enqueue(() async {
      final all = await readAll();
      final i = all.indexWhere((r) => r.id == record.id);
      if (i >= 0) {
        all[i] = record;
      } else {
        all.add(record);
      }
      await _write(all);
    });
    revision.value++;
    if (external) importedRevision.value++;
  }

  /// The whole file as text, ready to be copied to a backup.
  Future<String> exportJson() async =>
      _encode(
        await readAll(),
        profile: (await _readJson())?['profile'],
      );

  /// Merges a backup file's text into the records. Days that already exist
  /// are only replaced when the backup's version is newer.
  /// Throws [BackupFormatException] if the text is not a ShiftLog backup.
  Future<ImportResult> importJson(String text) async {
    final List<ShiftRecord> incoming;
    final Map<String, dynamic>? incomingProfile;
    try {
      final json = jsonDecode(text);
      if (json is! Map<String, dynamic> || json['app'] != 'shiftlog') {
        throw const BackupFormatException(
            'That is not a ShiftLog backup file.');
      }
      if ((json['version'] as int? ?? 0) > 1) {
        throw const BackupFormatException(
            'This backup was made by a newer version of the app.');
      }
      incoming = _recordsFrom(json);
      incomingProfile = json['profile'] as Map<String, dynamic>?;
    } on BackupFormatException {
      rethrow;
    } catch (_) {
      throw const BackupFormatException('That backup file is damaged.');
    }

    var changed = 0;
    var adoptedProfile = false;
    await _enqueue(() async {
      final byId = {for (final r in await readAll()) r.id: r};
      for (final r in incoming) {
        final current = byId[r.id];
        if (current == null || r.updatedAt.isAfter(current.updatedAt)) {
          byId[r.id] = r;
          changed++;
        }
      }
      // A backup's profile is only used if this device has none yet.
      final adopt =
          incomingProfile != null && (await readProfile()).isEmpty;
      if (changed > 0 || adopt) {
        await _write(byId.values.toList(),
            profile: adopt ? incomingProfile : null);
        adoptedProfile = adopt;
      }
    });
    if (changed > 0 || adoptedProfile) {
      revision.value++;
      importedRevision.value++;
    }
    if (changed > 0) {
      revision.value++;
      importedRevision.value++;
    }
    return ImportResult(total: incoming.length, changed: changed);
  }

  // ---- internals ----

  List<ShiftRecord> _recordsFrom(Map<String, dynamic> json) =>
      [
        for (final r in (json['records'] as List? ?? const []))
          ShiftRecord.fromJson(r as Map<String, dynamic>),
      ];

  String _encode(List<ShiftRecord> records, {Object? profile}) {
    records.sort((a, b) => a.date.compareTo(b.date));
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'shiftlog',
      'version': 1,
      'profile': profile,
      'records': [for (final r in records) r.toJson()],
    });
  }

  Future<void> _write(List<ShiftRecord> records, {Object? profile}) async {
    final file = await _resolve();
    // Saving records must never erase the profile: keep the stored one
    // unless a new one is given.
    final keep = profile ?? (await _readJson())?['profile'];
    // Write to a temp file, then rename: a crash mid-write can't corrupt
    // the real file.
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(_encode(records, profile: keep), flush: true);
    await tmp.rename(file.path);
  }

  Future<T> _enqueue<T>(Future<T> Function() task) {
    final next = _queue.then((_) => task());
    _queue = next.then<void>((_) {}, onError: (_) {});
    return next;
  }
}
