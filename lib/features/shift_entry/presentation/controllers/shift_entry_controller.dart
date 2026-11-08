import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../backup/data/backup_service.dart';
import '../../data/shift_record_store.dart';
import '../../domain/manager.dart';
import '../../domain/overtime_calculator.dart';
import '../../domain/shift_options.dart';
import '../../domain/shift_record.dart';
import '../../domain/supervisor.dart';

enum SubmissionStatus { draft, submitting, submitted }

/// State for the Shift Entry screen. Saves to a single records file through
/// [ShiftRecordStore] and copies it to Documents/ShiftLog via [BackupService].
class ShiftEntryController extends ChangeNotifier {
  ShiftEntryController({
    DateTime? date,
    bool? requireApprover,
    ShiftRecordStore? store,
    BackupService? backup,
  })  : date = date ?? DateTime.now(),
        _store = store ?? ShiftRecordStore(),
        _backup = backup ?? BackupService() {
    // Manager / Supervisor are only mandatory for today's entry. For any
    // earlier day both can stay empty (and start empty).
    this.requireApprover = requireApprover ?? _isToday(this.date);
    if (!this.requireApprover) _manager = null;

    // Reload the form after a backup is restored from the Profile tab.
    _store.importedRevision.addListener(_onStoreImported);
  }

  final DateTime date;

  /// When true, at least one of Manager / Supervisor must be selected.
  /// Defaults to true for today and false for previous days.
  late final bool requireApprover;

  final ShiftRecordStore _store;
  final BackupService _backup;

  double _timeIn = 8.0;
  double _timeOut = 19.0;
  double _breakHours = OvertimeCalculator.defaultBreakHours;
  Manager? _manager = Manager.all.first;
  Supervisor? _supervisor;
  double _drawerShort = 0;
  double _drawerOver = 0;
  String _notes = '';
  SubmissionStatus _status = SubmissionStatus.draft;
  bool _draftJustSaved = false;
  bool _disposed = false;

  double get timeIn => _timeIn;
  double get timeOut => _timeOut;
  double get breakHours => _breakHours;
  Manager? get manager => _manager;
  Supervisor? get supervisor => _supervisor;

  bool get hasApprover => _manager != null || _supervisor != null;

  /// True when the approver rule is satisfied (or not required at all).
  bool get approverOk => !requireApprover || hasApprover;

  static bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  /// Names for display, e.g. "Marcus Vance & Priya Nair".
  String get approverLabel => [_manager?.name, _supervisor?.name]
      .whereType<String>()
      .join(' & ');
  double get drawerShort => _drawerShort;
  double get drawerOver => _drawerOver;
  String get notes => _notes;
  SubmissionStatus get status => _status;
  bool get draftJustSaved => _draftJustSaved;

  OvertimeResult get overtime => OvertimeCalculator.calculate(
    timeIn: _timeIn,
    timeOut: _timeOut,
    breakHours: _breakHours,
  );

  bool get canSubmit =>
      approverOk &&
      _timeOut > _timeIn &&
      _status != SubmissionStatus.submitting;

  /// Used by the edit screen in History.
  bool get canSave => approverOk && _timeOut > _timeIn;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _store.importedRevision.removeListener(_onStoreImported);
    super.dispose();
  }

  void _onStoreImported() => load();

  /// Fills the form from today's entry in the file, if there is one.
  Future<void> load() async {
    final saved = await _store.find(ShiftRecord.keyFor(date));
    if (saved == null) return;
    _timeIn = saved.timeIn;
    _timeOut = saved.timeOut;
    _breakHours = saved.breakHours;
    _manager = Manager.all.where((m) => m.id == saved.managerId).firstOrNull;
    _supervisor =
        Supervisor.all.where((s) => s.id == saved.supervisorId).firstOrNull;
    _drawerShort = saved.shortAmount;
    _drawerOver = saved.overAmount;
    _notes = saved.notes;
    _status = saved.isSubmitted
        ? SubmissionStatus.submitted
        : SubmissionStatus.draft;
    notifyListeners();
  }

  ShiftRecord _toRecord(RecordStatus status) => ShiftRecord(
        id: ShiftRecord.keyFor(date),
        date: DateTime(date.year, date.month, date.day),
        timeIn: _timeIn,
        timeOut: _timeOut,
        breakHours: _breakHours,
        status: status,
        updatedAt: DateTime.now(),
        managerId: _manager?.id,
        managerName: _manager?.name,
        supervisorId: _supervisor?.id,
        supervisorName: _supervisor?.name,
        shortAmount: _drawerShort,
        overAmount: _drawerOver,
        notes: _notes,
      );

  /// Copies the records file to Documents/ShiftLog. Never blocks or fails
  /// a save: if the copy doesn't work, the private file is still correct.
  Future<void> _autoBackup() async {
    try {
      await _backup.backup(await _store.exportJson());
    } catch (_) {}
  }

  void setTimeIn(double? value) {
    if (value == null) return;
    _timeIn = value;
    notifyListeners();
  }

  void setTimeOut(double? value) {
    if (value == null) return;
    _timeOut = value;
    notifyListeners();
  }

  void setBreakHours(double? value) {
    if (value == null) return;
    _breakHours = value;
    notifyListeners();
  }

  void setManager(Manager? value) {
    _manager = value;
    notifyListeners();
  }

  void setSupervisor(Supervisor? value) {
    _supervisor = value;
    notifyListeners();
  }

  void setDrawerShort(String raw) {
    _drawerShort = double.tryParse(raw) ?? 0;
    notifyListeners();
  }

  void setDrawerOver(String raw) {
    _drawerOver = double.tryParse(raw) ?? 0;
    notifyListeners();
  }

  void setNotes(String value) {
    _notes = value;
    notifyListeners();
  }

  /// First tag becomes "[Tag]: ", following tags are appended with " • ".
  /// Duplicates are ignored.
  void addQuickTag(String tag) {
    if (!_notes.contains(tag)) {
      final trimmed = _notes.trim();
      _notes = trimmed.isNotEmpty ? '$trimmed • $tag' : '[$tag]: ';
      if (_notes.length > ShiftOptions.notesMaxLength) {
        _notes = _notes.substring(0, ShiftOptions.notesMaxLength);
      }
    }
    notifyListeners();
  }

  /// Saves edits made from History, keeping the day's original status
  /// (a submitted day stays submitted, a draft stays a draft).
  Future<ShiftRecord> saveEdits(RecordStatus keepStatus) async {
    final record = _toRecord(keepStatus);
    await _store.upsert(record, external: true);
    unawaited(_autoBackup());
    return record;
  }

  Future<void> saveDraft() async {
    await _store.upsert(_toRecord(RecordStatus.draft));
    unawaited(_autoBackup());
    _draftJustSaved = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    _draftJustSaved = false;
    notifyListeners();
  }

  Future<void> submit() async {
    if (!canSubmit) return;
    _status = SubmissionStatus.submitting;
    notifyListeners();
    try {
      await _store.upsert(_toRecord(RecordStatus.submitted));
      _status = SubmissionStatus.submitted;
      unawaited(_autoBackup());
    } catch (_) {
      _status = SubmissionStatus.draft; // let the user try again
      rethrow;
    } finally {
      notifyListeners();
    }
  }
}
