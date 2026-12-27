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
  /// source of truth, so this is only for carrying it forward.
  AppUser copyWith({String? fullName, String? phone, String? avatarUrl}) =>
      AppUser(
        id: id,
        role: role,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        avatarUrl: avatarUrl ?? this.avatarUrl,
      );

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
