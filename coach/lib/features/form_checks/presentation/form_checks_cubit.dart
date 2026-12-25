import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/app_clock.dart';
import '../data/form_checks_repository.dart';
import '../domain/form_check.dart';
import '../../../core/observability/app_log.dart';

/// Where the list of clips is.
///
/// The four states a screen has to tell apart: nothing asked yet, the read is
/// running, the read came back (with rows or with none), and the read failed.
/// "Empty" is its own state, not a success with an empty list, because a coach
/// with no clips and a coach whose read did not arrive are two different
/// screens.
enum FormChecksStatus { initial, loading, ready, error }

/// The clips waiting on this coach, and the answer he writes on one.
///
/// Immutable: a change is a new state, so a screen that rebuilds from the last
/// one it saw can never be shown a list from a request it did not wait for.
class FormChecksState extends Equatable {
  const FormChecksState({
    this.status = FormChecksStatus.initial,
    this.checks = const [],
    this.failure,
    this.sent = false,
  });

  final FormChecksStatus status;
  final List<FormCheck> checks;
  final Object? failure;

  /// True after an answer the server accepted, until the next one.
  final bool sent;

  bool get busy => status == FormChecksStatus.loading;
  /// A failure is a failure whether it stopped the read or an answer: the
  /// screens say the same sentence for both.
  bool get failed => status == FormChecksStatus.error || failure != null;
  bool get isEmpty => status == FormChecksStatus.ready && checks.isEmpty;

  /// The ones that still need him. The home screen counts the same number, so
  /// the two cannot disagree.
  List<FormCheck> get waiting => checks.where((c) => !c.isAnswered).toList();

  FormChecksState copyWith({
    FormChecksStatus? status,
    List<FormCheck>? checks,
    Object? failure,
    bool clearFailure = false,
    bool? sent,
  }) =>
      FormChecksState(
        status: status ?? this.status,
        checks: checks ?? this.checks,
        failure: clearFailure ? null : (failure ?? this.failure),
        sent: sent ?? this.sent,
      );

  @override
  List<Object?> get props => [status, checks, failure, sent];
}

class FormChecksCubit extends Cubit<FormChecksState> {
  FormChecksCubit(this._repo) : super(const FormChecksState());

  final FormChecksRepository _repo;

  Future<void> load() async {
    emit(state.copyWith(status: FormChecksStatus.loading, clearFailure: true));
    try {
      final checks = await _repo.load();
      if (isClosed) return;
      emit(FormChecksState(status: FormChecksStatus.ready, checks: checks));
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(status: FormChecksStatus.error, failure: error));
    }
  }

  Future<void> reload() => load();

  FormCheck? byId(String id) {
    for (final check in state.checks) {
      if (check.id == id) return check;
    }
    return null;
  }

  /// Opening a clip is not an error if the mark fails: he has still seen it,
  /// and the answer is what matters.
  Future<void> watched(String id) async {
    final check = byId(id);
    if (check == null || check.isWatched) return;
    try {
      await _repo.markWatched(id);
    } catch (error, stack) {
      AppLog.warn('form_checks_cubit', error, stack);
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(checks: [
      for (final c in state.checks)
        if (c.id == id)
          FormCheck(
            id: c.id,
            clientId: c.clientId,
            clientName: c.clientName,
            exercise: c.exercise,
            videoUrl: c.videoUrl,
            note: c.note,
            status: c.status,
            reply: c.reply,
            repliedAt: c.repliedAt,
            createdAt: c.createdAt,
            durationSeconds: c.durationSeconds,
            watchedAt: c.watchedAt ?? AppClock.now(),
          )
        else
          c,
    ]));
  }

  /// Sends the answer. False means the server refused it, and the screen says so.
  Future<bool> answer({required String id, required String body}) async {
    emit(state.copyWith(sent: false, clearFailure: true));
    try {
      await _repo.reply(id: id, body: body);
      final checks = await _repo.load();
      if (isClosed) return true;
      emit(state.copyWith(status: FormChecksStatus.ready, checks: checks, sent: true));
      return true;
    } catch (error) {
      if (isClosed) return false;
      emit(state.copyWith(failure: error, sent: false));
      return false;
    }
  }

  void clearSent() {
    if (!state.sent) return;
    emit(state.copyWith(sent: false));
  }
}
