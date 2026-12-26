import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/json_number.dart';

import '../../onboarding/domain/entities/goal_profile.dart';

/// Keeps a half-finished sign-up on the phone, so a restart in the middle of the
/// five steps does not make the person type everything again.
///
/// It is written to secure storage, not plain preferences: the draft holds the
/// password they typed, and a password does not belong in a readable file. The
/// record is cleared the moment the account exists.
class RegistrationDraftStore {
  const RegistrationDraftStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  static const String _key = 'registration_draft_v1';

  Future<Map<String, dynamic>?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map ? decoded.map((k, v) => MapEntry('$k', v)) : null;
    } catch (_) {
      // A draft that cannot be read is not worth failing a sign-up over.
      return null;
    }
  }

  Future<void> write(Map<String, dynamic> draft) async {
    try {
      await _storage.write(key: _key, value: jsonEncode(draft));
    } catch (_) {
      // Losing the draft is survivable; blocking the flow is not.
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {
      // Nothing to do: a stale draft is overwritten on the next write.
    }
  }
}

/// The draft itself: what the person typed, held for one journey.
class RegistrationDraft {
  RegistrationDraft({RegistrationDraftStore? store}) : _store = store;

  final RegistrationDraftStore? _store;

  String fullName = '';
  String email = '';
  String password = '';
  GoalAnswers answers = const GoalAnswers();

  bool get hasCredentials =>
      fullName.trim().isNotEmpty &&
      email.trim().isNotEmpty &&
      password.isNotEmpty;

  void keep(
      {required String fullName,
      required String email,
      required String password}) {
    this.fullName = fullName.trim();
    this.email = email.trim();
    this.password = password;
    _save();
  }

  void keepAnswers(GoalAnswers value) {
    answers = value;
    _save();
  }

  void clear() {
    fullName = '';
    email = '';
    password = '';
    answers = const GoalAnswers();
    _store?.clear();
  }

  /// Reads a stored draft back, if there is one. Called when the sign-up form
  /// or the questionnaire opens, so a restart lands on the answers already given.
  Future<void> restore() async {
    final stored = await _store?.read();
    if (stored == null) return;
    fullName = '${stored['full_name'] ?? fullName}';
    email = '${stored['email'] ?? email}';
    password = '${stored['password'] ?? password}';
    final raw = stored['answers'];
    if (raw is Map) {
      answers = GoalAnswers(
        goal: FitnessGoal.parse(raw['goal'] as String?),
        // The draft is read back from storage, and a value that came from the
        // API is a string ("78.0") while one this app wrote is a number. A bare
        // cast threw on the first kind and lost the whole questionnaire, so both
        // shapes go through the helper that knows them.
        weightKg: jsonDouble(raw['weight_kg']),
        heightCm: jsonDouble(raw['height_cm']),
        age: jsonInt(raw['age']),
        experience: ExperienceLevel.parse(raw['experience'] as String?),
        daysPerWeek: jsonInt(raw['days_per_week']),
        environment: TrainingEnvironment.parse(raw['environment'] as String?),
        injuries: raw['injuries'] as String?,
        preferredTime: raw['preferred_time'] as String?,
        complete: raw['complete'] == true,
      );
    }
  }

  void _save() {
    final store = _store;
    if (store == null) return;
    store.write({
      'full_name': fullName,
      'email': email,
      'password': password,
      'answers': {
        'goal': answers.goal?.dbValue,
        'weight_kg': answers.weightKg,
        'height_cm': answers.heightCm,
        'age': answers.age,
        'experience': answers.experience?.dbValue,
        'days_per_week': answers.daysPerWeek,
        'environment': answers.environment?.dbValue,
        'injuries': answers.injuries,
        'preferred_time': answers.preferredTime,
        'complete': answers.complete,
      },
    });
  }
}
