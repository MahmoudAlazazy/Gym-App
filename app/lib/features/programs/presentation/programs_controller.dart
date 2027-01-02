import 'package:flutter/foundation.dart';

import '../domain/entities/program_summary.dart';
import '../domain/usecases/browse_programs.dart';

/// The ready-made programs: the rows on screen, the two filters, and the total
/// the filter sheet's button shows.
///
/// The sheet asks for its own count while it is open, with the selection it is
/// holding and not yet applied, so the number on the button is the number of
/// programs that selection would leave.
class ProgramsController extends ChangeNotifier {
  ProgramsController({required this.browse});

  /// Null without an API, and then the screen shows what it was handed.
  final BrowsePrograms? browse;

  List<ProgramSummary> rows = const [];
  int total = 0;
  String? level;
  String? equipment;

  /// The goal the list is narrowed to, in the app's own goal words.
  String? goal;
  bool loading = false;
  bool failed = false;

  bool _disposed = false;

  bool get hasFilter => level != null || equipment != null || goal != null;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    final read = browse;
    if (read == null) return;
    _change(() {
      loading = true;
      failed = false;
    });
    try {
      final page =
          await read(level: level, equipment: equipment, goal: goal, limit: 50);
      if (_disposed) return;
      _change(() {
        rows = page.items;
        total = page.total;
        loading = false;
      });
    } catch (_) {
      if (_disposed) return;
      _change(() {
        failed = true;
        loading = false;
      });
    }
  }

  /// What the sheet came back with. The caller reloads afterwards.
  void apply({String? level, String? equipment, String? goal}) {
    _change(() {
      this.level = level;
      this.equipment = equipment;
      this.goal = goal;
    });
  }

  void clearFilters() => apply(level: null, equipment: null, goal: null);

  /// The count for a selection that has not been applied yet.
  ///
  /// The endpoint answers the total for any filter, so the sheet asks it rather
  /// than counting a list that may only be one page of the answer.
  Future<int> countFor({String? level, String? equipment, String? goal}) async {
    final read = browse;
    if (read == null) return rows.length;
    try {
      final page =
          await read(level: level, equipment: equipment, goal: goal, limit: 1);
      return page.total;
    } catch (_) {
      return total;
    }
  }
}
