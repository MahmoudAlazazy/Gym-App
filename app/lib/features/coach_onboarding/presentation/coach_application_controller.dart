import 'package:flutter/foundation.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/state/controller.dart';
import '../../notifications/domain/repositories/notification_presenter.dart';
import '../domain/entities/coach_application.dart';
import '../domain/usecases/submit_coach_application.dart';

/// What the coach flow can be showing instead of the success screen.
enum CoachFlowError { demo, incomplete, failed }

/// The three-step flow's state: which page is showing, whether a submit is in
/// flight, and why the last one did not go through.
///
/// It holds no text: the screens turn [error] into words in the user's language.
class CoachApplicationController extends Controller {
  CoachApplicationController(
    this._submitApplication, {
    int? initialStep,
    NotificationPresenter? presenter,
  })  : _presenter = presenter,
        _page = switch (initialStep) {
          1 => 1,
          2 => 2,
          _ => 0,
        };

  final SubmitCoachApplication? _submitApplication;

  /// Asked only after a real submission, when the app has something to tell him
  /// about. Null in a test or a demo build.
  final NotificationPresenter? _presenter;

  int _page;
  CoachFlowError? _error;
  String? _detail;

  int get page => _page;
  CoachFlowError? get error => _error;

  /// The provider's own message, kept for the error bar so a failure is
  /// specific rather than generic.
  String? get detail => _detail;

  /// With no use case there is no backend, and the flow says so instead of
  /// pretending to save.
  bool get isDemo => _submitApplication == null;

  void openRegistration() {
    _page = 1;
    _clearError();
    notifyListeners();
  }

  void showIntro() {
    _page = 0;
    _clearError();
    notifyListeners();
  }

  void dismissError() {
    _clearError();
    notifyListeners();
  }

  /// Returns true when the application was written and set to pending, which is
  /// the only case where the success screen may be shown.
  Future<bool> submit(CoachApplication application) async {
    final useCase = _submitApplication;
    if (useCase == null) {
      _error = CoachFlowError.demo;
      notifyListeners();
      return false;
    }
    _clearError();
    final ok = await run(() => useCase.submit(application));
    if (ok) {
      _page = 2;
      notifyListeners();
      // The application is in and a decision will land on this phone, so this
      // is the moment the ask makes sense. It cannot throw, and a no changes
      // nothing here: the decision still arrives in the list.
      await _presenter?.ensurePermission();
      return true;
    }
    final failure = this.failure;
    _error = failure is AppException && failure.code == 'incomplete'
        ? CoachFlowError.incomplete
        : CoachFlowError.failed;
    _detail = failure is AppException ? failure.message : failure?.toString();
    notifyListeners();
    return false;
  }

  void _clearError() {
    _error = null;
    _detail = null;
  }
}

/// Kept for tests that want to assert on the controller directly.
@visibleForTesting
int pageAfterSubmit(CoachApplicationController c) => c.page;
