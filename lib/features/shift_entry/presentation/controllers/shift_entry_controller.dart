import 'package:flutter/foundation.dart';

import '../../data/shift_record_store.dart';
import '../../domain/manager.dart';
import '../../domain/overtime_calculator.dart';
import '../../domain/shift_options.dart';
import '../../domain/shift_record.dart';

enum SubmissionStatus { draft, submitting, submitted }

/// State for the Shift Entry screen. Saves to a single records file
/// through [ShiftRecordStore].
class ShiftEntryController extends ChangeNotifier {
  ShiftEntryController({DateTime? date, ShiftRecordStore? store})
      : date = date ?? DateTime.now(),
        _store = store ?? ShiftRecordStore();

  final DateTime date;
  final ShiftRecordStore _store;

  double _timeIn = 8.0;
  double _timeOut = 19.0;
  Manager? _manager = Manager.all.first;
  double _drawerShort = 0;
  double _drawerOver = 0;
  String _notes = '';
  SubmissionStatus _status = SubmissionStatus.draft;
  bool _draftJustSaved = false;
  bool _disposed = false;
  bool _needsStorageAccess = false;

  double get timeIn => _timeIn;
  double get timeOut => _timeOut;
  Manager? get manager => _manager;
  double get drawerShort => _drawerShort;
  double get drawerOver => _drawerOver;
  String get notes => _notes;
  SubmissionStatus get status => _status;
  bool get draftJustSaved => _draftJustSaved;

  /// True on Android until the user allows file access (needed so the
  /// records file can live in Documents/ShiftLog and survive an uninstall).
  bool get needsStorageAccess => _needsStorageAccess;

  static const double scheduledHours = OvertimeCalculator.defaultBaseline;

  OvertimeResult get overtime =>
      OvertimeCalculator.calculate(timeIn: _timeIn, timeOut: _timeOut);

  bool get canSubmit =>
      _manager != null &&
      _timeOut > _timeIn &&
      _status != SubmissionStatus.submitting;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Fills the form from today's entry in the file, if there is one.
  Future<void> load() async {
    _needsStorageAccess = await _store.needsPublicAccess;
    final saved = await _store.find(ShiftRecord.keyFor(date));
    if (saved == null) {
      notifyListeners();
      return;
    }
    _timeIn = saved.timeIn;
    _timeOut = saved.timeOut;
    _manager = Manager.all.where((m) => m.id == saved.managerId).firstOrNull;
    _drawerShort = saved.shortAmount;
    _drawerOver = saved.overAmount;
    _notes = saved.notes;
    _status = saved.isSubmitted
        ? SubmissionStatus.submitted
        : SubmissionStatus.draft;
    notifyListeners();
  }

  /// Asks for file access, then reloads (this also picks up records left
  /// in the public folder by a previous install).
  Future<void> requestStorageAccess() async {
    final granted = await _store.requestPublicAccess();
    if (granted) await load();
  }

  ShiftRecord _toRecord(RecordStatus status) => ShiftRecord(
        id: ShiftRecord.keyFor(date),
        date: DateTime(date.year, date.month, date.day),
        timeIn: _timeIn,
        timeOut: _timeOut,
        status: status,
        updatedAt: DateTime.now(),
        managerId: _manager?.id,
        managerName: _manager?.name,
        shortAmount: _drawerShort,
        overAmount: _drawerOver,
        notes: _notes,
      );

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

  void setManager(Manager? value) {
    _manager = value;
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

  Future<void> saveDraft() async {
    await _store.upsert(_toRecord(RecordStatus.draft));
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
    } catch (_) {
      _status = SubmissionStatus.draft; // let the user try again
      rethrow;
    } finally {
      notifyListeners();
    }
  }
}
