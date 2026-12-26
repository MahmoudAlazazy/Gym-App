import 'package:flutter/foundation.dart';

import '../../../../core/error/app_exception.dart';
import '../domain/content_page.dart';
import '../domain/content_source.dart';

/// The three states of a written page: loading, a failure he can retry, and the
/// page itself.
///
/// It was four setState calls on the screen. The page listens now.
class ContentPageController extends ChangeNotifier {
  ContentPageController({required this.slug, required this.source});

  final String slug;

  /// Null in a build with no API: the page is then simply missing.
  final ContentSource? source;

  ContentPage? page;
  bool busy = true;
  bool failed = false;

  /// True for a page the admin has not published: not a fault, just empty.
  bool missing = false;

  bool _disposed = false;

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
    final read = source;
    _change(() {
      busy = true;
      failed = false;
      missing = false;
    });
    try {
      final loaded = read == null ? null : await read.bySlug(slug);
      if (_disposed) return;
      _change(() {
        page = loaded;
        missing = loaded == null;
        busy = false;
      });
    } on AppException catch (e) {
      if (_disposed) return;
      _change(() {
        busy = false;
        // A page the admin has not published is not a fault: it is empty.
        missing = e.code == 'not_found';
        failed = !missing;
      });
    } catch (_) {
      if (_disposed) return;
      _change(() {
        busy = false;
        failed = true;
      });
    }
  }
}
