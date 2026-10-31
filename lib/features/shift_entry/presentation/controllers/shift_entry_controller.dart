import 'package:flutter/foundation.dart';

import '../../domain/manager.dart';
import '../../domain/overtime_calculator.dart';
import '../../domain/shift_options.dart';

enum SubmissionStatus { draft, submitting, submitted }

/// Holds all state for the Shift Entry screen.
/// Uses ChangeNotifier so there are zero extra dependencies; it can be
/// swapped for Riverpod/Bloc later without restructuring the widgets.
class ShiftEntryController extends ChangeNotifier {
  ShiftEntryController({DateTime? date}) : date = date ?? DateTime.now();

  final DateTime date;

  double _timeIn = 8.0;
  double _timeOut = 19.0;
  Manager? _manager = Manager.all.first;
  double _drawerShort = 0;
  double _drawerOver = 0;
  String _notes = '';
  SubmissionStatus _status = SubmissionStatus.draft;
  bool _draftJustSaved = false;

  double get timeIn => _timeIn;
  double get timeOut => _timeOut;
  Manager? get manager => _manager;
  double get drawerShort => _drawerShort;
  double get drawerOver => _drawerOver;
  String get notes => _notes;
  SubmissionStatus get status => _status;
  bool get draftJustSaved => _draftJustSaved;

  static const double scheduledHours = OvertimeCalculator.defaultBaseline;

  OvertimeResult get overtime =>
      OvertimeCalculator.calculate(timeIn: _timeIn, timeOut: _timeOut);

  bool get canSubmit =>
      _manager != null &&
      _timeOut > _timeIn &&
      _status != SubmissionStatus.submitting;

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
    // TODO: persist locally (shared_preferences / drift / hive).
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
    // TODO: replace with a repository call to your backend.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    _status = SubmissionStatus.submitted;
    notifyListeners();
  }
}
