import 'package:flutter/foundation.dart';

import '../domain/entities/exercise_attribution.dart';
import '../domain/usecases/load_attributions.dart';

/// The licences the page lists: what came back, whether the read failed, and
/// whether it is still in flight.
///
/// It was three setState calls on the screen. The page listens now.
class CreditsController extends ChangeNotifier {
  CreditsController({required this.load});

  /// Null in a build with no API, and then the page lists what it was handed.
  final LoadAttributions? load;

  List<ExerciseAttribution>? loaded;
  bool failed = false;

  bool _disposed = false;

  /// True while the first read is still running.
  bool get loading => load != null && loaded == null && !failed;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  Future<void> read() async {
    final read = load;
    if (read == null) return;
    _change(() => failed = false);
    try {
      final rows = await read();
      if (_disposed) return;
      _change(() => loaded = rows);
    } catch (_) {
      if (_disposed) return;
      _change(() => failed = true);
    }
  }
}
