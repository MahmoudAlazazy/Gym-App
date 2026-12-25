import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/document_picker.dart';
import '../data/coach_application_repository.dart';
import '../domain/entities/coach_application.dart';

/// Where the registration flow stands: which screen, what he typed, and the
/// application that is waiting on the emailed code.
class CoachApplicationState {
  const CoachApplicationState({
    this.page = 0,
    this.email,
    this.password,
    this.busy = false,
    this.document,
    this.pendingApplication,
  });

  /// 0 the account, 1 the three steps, 2 the success screen, 3 the emailed code.
  final int page;

  final String? email;
  final String? password;
  final bool busy;

  /// The document he picked, still on the phone. It is uploaded on the last
  /// step, because uploading needs the session the account creation returns.
  final StoredDocument? document;

  /// The application waiting on the code. It is submitted again, unchanged,
  /// once the code is accepted and the account exists.
  final CoachApplication? pendingApplication;

  CoachApplicationState copyWith({
    int? page,
    String? email,
    String? password,
    bool? busy,
    StoredDocument? document,
    CoachApplication? pendingApplication,
    bool clearPending = false,
  }) =>
      CoachApplicationState(
        page: page ?? this.page,
        email: email ?? this.email,
        password: password ?? this.password,
        busy: busy ?? this.busy,
        document: document ?? this.document,
        pendingApplication:
            clearPending ? null : (pendingApplication ?? this.pendingApplication),
      );
}

/// What sending the code from the mail ended in.
class VerifyCodeOutcome {
  const VerifyCodeOutcome({required this.accepted, this.message});

  final bool accepted;

  /// The sentence to put in front of him when the server could not be asked.
  final String? message;
}

/// Registration, end to end, as one state.
///
/// The account is created on the last step, not the first: the address and
/// password wait here while he fills the three steps and picks his document,
/// and only a finished application creates a user. A coach who closes the app
/// halfway leaves nothing behind on the server.
///
/// The document picker and the toasts stay with the widget; what is here is the
/// flow itself and the writes that move it.
class CoachApplicationCubit extends Cubit<CoachApplicationState> {
  CoachApplicationCubit({required this.repository})
      : super(CoachApplicationState(page: repository.hasSession ? 1 : 0));

  final CoachApplicationRepository repository;

  /// Keeps what he typed and moves on. Nothing is sent anywhere yet.
  void continueWithAccount(String email, String password) {
    emit(state.copyWith(email: email, password: password, page: 1));
  }

  void setDocument(StoredDocument document) => emit(state.copyWith(document: document));

  /// Fills the application in, then creates the account when there is none and
  /// submits it. Returns the sentence to show when it did not go, or null when
  /// the flow moved on.
  Future<String?> submit(
    CoachApplication application, {
    required String Function(Object error) errorText,
  }) async {
    if (state.busy) return null;
    emit(state.copyWith(busy: true));
    try {
      if (!repository.hasSession) {
        final email = state.email;
        final password = state.password;
        if (email == null || password == null) {
          throw StateError('the account details are missing');
        }
        final signedIn = await repository.createAccount(email: email, password: password);
        if (isClosed) return null;
        if (!signedIn) {
          // Nothing exists on the server yet: the signup waits in a pending row
          // until the code from the mail is entered here. The application he
          // just filled in is kept and sent after that.
          emit(state.copyWith(
            busy: false,
            pendingApplication: application,
            page: 3,
          ));
          return null;
        }
      }

      final bytes = state.document?.bytes;
      final extension = state.document?.extension;
      final chosen = application.verificationPath;
      if ((bytes == null || extension == null) &&
          chosen != null &&
          chosen.startsWith('pending://')) {
        // A local marker must never be stored as if it were a document on the
        // server.
        throw StateError('the document was not uploaded');
      }
      final path = bytes == null || extension == null
          ? chosen
          : await repository.uploadDocument(bytes: bytes, extension: extension);

      await repository.save(application.copyWith(verificationPath: path));
      await repository.submit();
      if (isClosed) return null;
      emit(state.copyWith(busy: false, page: 2));
      return null;
    } catch (error) {
      if (isClosed) return null;
      emit(state.copyWith(busy: false));
      // The code says what happened; the sentence says what he can do. The
      // exception itself is never put on the screen.
      return errorText(error);
    }
  }

  /// The code from the mail. On success the account exists and the application
  /// that was waiting goes up, so the flow ends where it always did.
  Future<VerifyCodeOutcome> verifyCode(
    String code, {
    required String Function(Object error) errorText,
  }) async {
    final email = state.email;
    final application = state.pendingApplication;
    if (email == null || application == null) {
      return const VerifyCodeOutcome(accepted: false);
    }
    emit(state.copyWith(busy: true));
    try {
      final ok = await repository.verifyEmailCode(email: email, code: code);
      if (isClosed) return const VerifyCodeOutcome(accepted: false);
      emit(state.copyWith(busy: false));
      if (!ok) return const VerifyCodeOutcome(accepted: false);
      emit(state.copyWith(clearPending: true));
      final message = await submit(application, errorText: errorText);
      return VerifyCodeOutcome(accepted: message == null, message: message);
    } catch (error) {
      if (isClosed) return const VerifyCodeOutcome(accepted: false);
      emit(state.copyWith(busy: false));
      return VerifyCodeOutcome(accepted: false, message: errorText(error));
    }
  }
}
