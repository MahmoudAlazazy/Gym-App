import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/services/avatar_picker.dart';
import '../../auth/domain/entities/app_user.dart';
import '../../auth/domain/usecases/auth_usecases.dart';
import '../../memberships/domain/entities/membership_plan.dart';
import '../../memberships/domain/usecases/load_membership_offers.dart';
import '../domain/repositories/avatar_repository.dart';

/// What the profile page draws: who is signed in, the photo on his profile, the
/// coach he is with and the plan he holds.
class ProfileState {
  const ProfileState({
    this.user,
    this.offers,
    this.avatarUrl,
    this.photoFailed = false,
    this.saved = false,
    this.busy = false,
    this.failure,
    this.isDemo = false,
    this.canSave = false,
  });

  final AppUser? user;
  final MembershipOffers? offers;

  /// The photo to draw: the one just uploaded, or the one his profile carries.
  final String? avatarUrl;

  /// True only when a photo was attempted and failed, so a cancel stays quiet.
  final bool photoFailed;

  /// True after a save that the server accepted, until the next edit.
  final bool saved;
  final bool busy;

  /// The last failure, cleared by the next action.
  final Object? failure;

  /// True when there is no backend, so the screen says what it cannot do
  /// instead of offering an upload that would go nowhere.
  final bool isDemo;

  /// True when the account can be saved from here. Without it the screen shows
  /// the values as text rather than offering an edit that would go nowhere.
  final bool canSave;

  /// The same state with the named fields replaced. [user], [offers],
  /// [avatarUrl] and [failure] are nullable and are cleared on purpose, so
  /// passing null clears them and leaving the argument out keeps them.
  ProfileState copyWith({
    Object? user = _keep,
    Object? offers = _keep,
    Object? avatarUrl = _keep,
    bool? photoFailed,
    bool? saved,
    bool? busy,
    Object? failure = _keep,
    bool? isDemo,
    bool? canSave,
  }) =>
      ProfileState(
        user: identical(user, _keep) ? this.user : user as AppUser?,
        offers: identical(offers, _keep)
            ? this.offers
            : offers as MembershipOffers?,
        avatarUrl:
            identical(avatarUrl, _keep) ? this.avatarUrl : avatarUrl as String?,
        photoFailed: photoFailed ?? this.photoFailed,
        saved: saved ?? this.saved,
        busy: busy ?? this.busy,
        failure: identical(failure, _keep) ? this.failure : failure as Object?,
        isDemo: isDemo ?? this.isDemo,
        canSave: canSave ?? this.canSave,
      );

  @override
  bool operator ==(Object other) =>
      other is ProfileState &&
      other.user == user &&
      identical(other.offers, offers) &&
      other.avatarUrl == avatarUrl &&
      other.photoFailed == photoFailed &&
      other.saved == saved &&
      other.busy == busy &&
      other.failure == failure &&
      other.isDemo == isDemo &&
      other.canSave == canSave;

  @override
  int get hashCode => Object.hash(user, offers, avatarUrl, photoFailed, saved,
      busy, failure, isDemo, canSave);
}

/// One value that means "leave this field as it is", so a copy can clear a
/// nullable field without a second flag for every one of them.
const Object _keep = Object();

/// The profile page's state, and the actions that change it. It calls use cases
/// and nothing else; a failed side read leaves that section out rather than
/// emptying the whole page.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    this.loadCurrentUser,
    this.loadOffers,
    this.avatarRepository,
    this.updateProfile,
    this.picker = const AvatarPicker(),
  }) : super(ProfileState(
          isDemo: loadCurrentUser == null || avatarRepository == null,
          canSave: updateProfile != null,
        ));

  final LoadCurrentUser? loadCurrentUser;
  final LoadMembershipOffers? loadOffers;
  final AvatarRepository? avatarRepository;

  /// Saves the name and the phone. Null when there is no backend to save to,
  /// which is also what hides the Update button.
  final UpdateProfile? updateProfile;
  final AvatarPicker picker;

  AppUser? get user => state.user;

  /// The photo to draw: the one just uploaded, or the one his profile carries.
  String? get avatarUrl => state.avatarUrl ?? state.user?.avatarUrl;

  String? get name => state.user?.fullName;
  String? get phone => state.user?.phone;

  /// The client's coach, from the membership he holds.
  String? get coachName =>
      state.offers?.active?.coachName ?? state.offers?.coachName;
  ActiveMembership? get active => state.offers?.active;

  bool get isDemo => state.isDemo;
  bool get photoFailed => state.photoFailed;
  bool get canSave => state.canSave;
  bool get saved => state.saved;
  bool get busy => state.busy;
  Object? get failure => state.failure;

  /// The one sentence a failed save earns: no connection, a session that ended,
  /// a value the server refused, or something unexpected.
  String? get saveProblem {
    final failure = state.failure;
    if (failure == null) return null;
    if (failure is AppException) {
      if (failure.isNetwork || failure.code == 'timeout') return 'network';
      if (failure.isSessionExpired) return 'session';
      if (failure.code == 'validation_failed' ||
          failure.code == 'bad_request') {
        return 'invalid';
      }
      if (failure.code == 'too_many_requests') return 'busy';
    }
    return 'failed';
  }

  /// A name has to be something: an account with a blank name shows as "Your
  /// profile" everywhere and the club cannot tell who he is.
  static bool nameIsUsable(String value) {
    final name = value.trim();
    return name.isNotEmpty && name.length <= 120;
  }

  /// The same rule the API applies. Empty is allowed and means "no number".
  static final RegExp _phonePattern = RegExp(r'^\+?[0-9][0-9\s()-]{6,19}$');

  static bool phoneIsUsable(String value) {
    final phone = value.trim();
    return phone.isEmpty || _phonePattern.hasMatch(phone);
  }

  /// Runs [action] with the page busy, and keeps whatever it threw. The values
  /// already on the page stay while it runs, and an action that finishes after
  /// the cubit closed writes nothing.
  Future<bool> _run(Future<void> Function() action) async {
    if (state.busy) return false;
    emit(state.copyWith(busy: true, failure: null, saved: false));
    Object? failure;
    try {
      await action();
    } catch (error) {
      failure = error;
    }
    if (isClosed) return failure == null;
    emit(state.copyWith(busy: false, failure: failure));
    return failure == null;
  }

  /// Saves what he changed. The server's answer replaces the account on screen,
  /// so a value it trimmed or refused is what he sees afterwards.
  Future<bool> save({required String fullName, required String phone}) async {
    final useCase = updateProfile;
    if (useCase == null) return false;
    var ok = false;
    await _run(() async {
      final result =
          await useCase(fullName: fullName.trim(), phone: phone.trim());
      final user = result.fold(
          (failure) => throw AppException(failure.message, code: failure.code),
          (user) => user);
      emit(state.copyWith(user: user, avatarUrl: user.avatarUrl));
      ok = true;
    });
    if (ok) emit(state.copyWith(saved: true));
    return ok;
  }

  /// A new edit clears the saved line, so it never sits under a value that has
  /// changed since.
  void clearSaved() {
    if (!state.saved) return;
    emit(state.copyWith(saved: false));
  }

  Future<void> load() async {
    final useCase = loadCurrentUser;
    if (useCase == null) return;
    await _run(() async {
      final result = await useCase();
      final failure = result.fold((failure) => failure, (_) => null);
      if (failure != null) {
        throw AppException(failure.message, code: failure.code);
      }
      final user = result.fold((_) => null, (user) => user);
      emit(state.copyWith(user: user, avatarUrl: user?.avatarUrl));
      if (user == null) return;
      // The side reads are best effort: one failing section must not blank the
      // page he came here to see.
      MembershipOffers? offers;
      try {
        offers = await loadOffers?.call();
      } catch (_) {
        offers = null;
      }
      emit(state.copyWith(offers: offers));
    });
  }

  /// Returns true when a new photo is on his profile.
  Future<bool> changePhoto() async {
    final repository = avatarRepository;
    if (repository == null) return false;
    emit(state.copyWith(photoFailed: false, failure: null));
    var saved = false;
    await _run(() async {
      final picked = await picker.pick();
      if (picked == null) return;
      final url = await repository.upload(
          bytes: picked.bytes, extension: picked.extension);
      emit(state.copyWith(avatarUrl: url));
      saved = true;
    });
    if (!saved && state.failure != null) {
      emit(state.copyWith(photoFailed: true));
    }
    return saved;
  }
}
