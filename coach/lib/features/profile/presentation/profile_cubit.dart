import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/domain/coach_profile.dart';
import '../../auth/presentation/session_cubit.dart';

/// The profile screen's editable copy of the coach's own row.
///
/// One immutable state: whether a save is in flight, and whether the last one
/// failed. The row itself belongs to the session, so this never holds a second
/// copy of it that could disagree.
class ProfileState extends Equatable {
  const ProfileState({this.saving = false, this.failed = false});

  final bool saving;
  final bool failed;

  ProfileState copyWith({bool? saving, bool? failed}) =>
      ProfileState(saving: saving ?? this.saving, failed: failed ?? this.failed);

  @override
  List<Object?> get props => [saving, failed];
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._session) : super(const ProfileState());

  final SessionCubit _session;

  bool get saving => state.saving;

  CoachProfile? get profile => _session.profile;

  Future<bool> save({
    required String fullName,
    required String phone,
    required String headline,
    required String bio,
    required String specialty,
    required String city,
    required String years,
  }) async {
    emit(state.copyWith(saving: true, failed: false));
    final ok = await _session.saveProfile(
      fullName: fullName.trim(),
      phone: phone.trim(),
      headline: headline.trim(),
      bio: bio.trim(),
      specialty: specialty.trim(),
      city: city.trim(),
      yearsExperience: int.tryParse(years.trim()),
    );
    if (isClosed) return ok;
    emit(ProfileState(saving: false, failed: !ok));
    return ok;
  }
}
