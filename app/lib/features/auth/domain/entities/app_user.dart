/// Who is signed in, as the app needs him.
///
/// The role comes from `public.profiles`, never from the sign-up call: the
/// trigger that creates the profile always writes 'client', so a client cannot
/// make himself a coach by passing metadata.
enum UserRole {
  client,
  coach,
  admin;

  /// The database spelling, or null when it is not one of the three.
  static UserRole? parse(String? raw) {
    for (final role in values) {
      if (role.name == raw) return role;
    }
    return null;
  }
}

/// One value that means "leave this field as it is", so a copy can clear a
/// nullable field: a profile with no phone has to be able to say so.
const Object _keep = Object();

class AppUser {
  const AppUser({
    required this.id,
    required this.role,
    this.fullName,
    this.phone,
    this.avatarUrl,
  });

  final String id;
  final UserRole role;
  final String? fullName;
  final String? phone;
  final String? avatarUrl;

  /// A copy with the fields a save can change. The server's answer is the
  /// source of truth, so this is only for carrying it forward. Passing null
  /// clears a field, and leaving the argument out keeps it.
  AppUser copyWith({
    Object? fullName = _keep,
    Object? phone = _keep,
    Object? avatarUrl = _keep,
  }) =>
      AppUser(
        id: id,
        role: role,
        fullName:
            identical(fullName, _keep) ? this.fullName : fullName as String?,
        phone: identical(phone, _keep) ? this.phone : phone as String?,
        avatarUrl:
            identical(avatarUrl, _keep) ? this.avatarUrl : avatarUrl as String?,
      );

  /// Two reads of the same account are the same account, so a state that only
  /// re-reads him is not a change the screens have to redraw.
  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.id == id &&
      other.role == role &&
      other.fullName == fullName &&
      other.phone == phone &&
      other.avatarUrl == avatarUrl;

  @override
  int get hashCode => Object.hash(id, role, fullName, phone, avatarUrl);

  bool get isCoach => role == UserRole.coach;

  /// The first word of the name, for the home greeting. Null when the profile
  /// has no name yet, so the screen can say "there" instead of inventing one.
  String? get firstName {
    final name = fullName?.trim();
    if (name == null || name.isEmpty) return null;
    return name.split(RegExp(r'\s+')).first;
  }
}

/// What a sign-up call came back with.
///
/// With email confirmation switched on there is no session yet, so there is no
/// user to read and the app has to say "check your inbox" rather than pretend
/// somebody is signed in.
class SignUpOutcome {
  const SignUpOutcome({this.user, required this.needsConfirmation});

  final AppUser? user;
  final bool needsConfirmation;
}
