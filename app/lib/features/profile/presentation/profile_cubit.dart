import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/services/avatar_picker.dart';
import '../../auth/domain/entities/app_user.dart';
import '../../auth/domain/usecases/auth_usecases.dart';
import '../../memberships/domain/entities/membership_plan.dart';
import '../../memberships/domain/usecases/load_membership_offers.dart';
import '../domain/repositories/avatar_repository.dart';

/// Who is signed in, the photo, the coach and the plan, as one immutable value.
class ProfileState {
  const ProfileState({
    this.user,
    this.offers,
    this.avatarUrl,
    this.photoFailed = false,
    this.saved = false,
    this.busy = false,
    this.failure,
  });

  const ProfileState.initial() : this();

  final AppUser? user;
  final MembershipOffers? offers;
  final String? avatarUrl;
  final bool photoFailed;
  final bool saved;
  final bool busy;
  final Object? failure;

  ProfileState copyWith({
    AppUser? user,
    MembershipOffers? offers,
    String? avatarUrl,
    bool? photoFailed,
    bool? saved,
    bool? busy,
    Object? failure,
    bool clearFailure = false,
  }) =>
      ProfileState(
        user: user ?? this.user,
        offers: offers ?? this.offers,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        photoFailed: photoFailed ?? this.photoFailed,
        saved: saved ?? this.saved,
        busy: busy ?? this.busy,
        failure: clearFailure ? null : (failure ?? this.failure),
      );
}

/// Who is signed in, the photo on his profile, the coach he is with and the plan
/// he holds. This app is the client's, so there is one page rather than two: a
/// coach account that signs in here sees the same client page, because coaching
/// lives in the coach app. A failed side read leaves that section out rather
/// than emptying the whole page.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    this.loadCurrentUser,
    this.loadOffers,
    this.avatarRepository,
    this.updateProfile,
    this.picker = const AvatarPicker(),
  }) : super(const ProfileState.initial());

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

  /// True when there is no backend, so the screen says what it cannot do
  /// instead of offering an upload that would go nowhere.
  bool get isDemo => loadCurrentUser == null || avatarRepository == null;

  /// True only when a photo was attempted and failed, so a cancel stays quiet.
  bool get photoFailed => state.photoFailed;

  /// True when the account can be saved from here. Without it the screen shows
  /// the values as text rather than offering an edit that would go nowhere.
  bool get canSave => updateProfile != null;

  /// True after a save that the server accepted, until the next edit.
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
      if (failure.code == 'validation_failed' || failure.code == 'bad_request')
        return 'invalid';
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

  /// Saves what he changed. The server's answer replaces the account on screen,
  /// so a value it trimmed or refused is what he sees afterwards.
  Future<bool> save({required String fullName, required String phone}) async {
    final useCase = updateProfile;
    if (useCase == null) return false;
    emit(state.copyWith(busy: true, saved: false, clearFailure: true));
    try {
      final result =
          await useCase(fullName: fullName.trim(), phone: phone.trim());
      final user = result.fold(
          (failure) => throw AppException(failure.message, code: failure.code),
          (user) => user);
      emit(ProfileState(
        user: user,
        offers: state.offers,
        avatarUrl: user.avatarUrl,
        saved: true,
      ));
      return true;
    } catch (e) {
      emit(ProfileState(
        user: state.user,
        offers: state.offers,
        avatarUrl: state.avatarUrl,
        failure: e,
      ));
      return false;
    }
  }

  /// A new edit clears the saved line, so it never sits under a value that has
  /// changed since.
  void clearSaved() {
    if (!state.saved) return;
    emit(ProfileState(
      user: state.user,
      offers: state.offers,
      avatarUrl: state.avatarUrl,
      photoFailed: state.photoFailed,
    ));
  }

  Future<void> load() async {
    final useCase = loadCurrentUser;
    if (useCase == null) return;
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      final result = await useCase();
      final failure = result.fold((failure) => failure, (_) => null);
      if (failure != null) {
        throw AppException(failure.message, code: failure.code);
      }
      final user = result.fold((_) => null, (user) => user);
      final offers = user == null
          // The side reads are best effort: one failing section must not blank
          // the page he came here to see.
          ? state.offers
          : await _quietly(() => loadOffers?.call());
      emit(ProfileState(
        user: user,
        offers: offers,
        avatarUrl: user?.avatarUrl,
        photoFailed: state.photoFailed,
        saved: state.saved,
      ));
    } catch (e) {
      emit(ProfileState(
        user: state.user,
        offers: state.offers,
        avatarUrl: state.avatarUrl,
        photoFailed: state.photoFailed,
        saved: state.saved,
        failure: e,
      ));
    }
  }

  /// A side read that is allowed to fail: a section the profile could not load
  /// is left out, and the rest of the page still shows.
  Future<T?> _quietly<T>(Future<T?>? Function() read) async {
    try {
      return await read();
    } catch (_) {
      return null;
    }
  }

  /// Returns true when a new photo is on his profile.
  Future<bool> changePhoto() async {
    final repository = avatarRepository;
    if (repository == null) return false;
    emit(state.copyWith(photoFailed: false, busy: true, clearFailure: true));
    try {
      final picked = await picker.pick();
      if (picked == null) {
        emit(state.copyWith(busy: false));
        return false;
      }
      final url = await repository.upload(
          bytes: picked.bytes, extension: picked.extension);
      emit(state.copyWith(avatarUrl: url, busy: false));
      return true;
    } catch (e) {
      emit(state.copyWith(busy: false, failure: e, photoFailed: true));
      return false;
    }
  }
}
