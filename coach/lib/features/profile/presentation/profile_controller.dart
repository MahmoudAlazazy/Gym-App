import 'package:flutter/foundation.dart';

import '../../auth/domain/coach_profile.dart';
import '../../auth/presentation/session_controller.dart';

/// The profile screen's editable copy of the coach's own row.
class ProfileController extends ChangeNotifier {
  ProfileController(this._session);

  final SessionController _session;

  bool _saving = false;
  bool get saving => _saving;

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
    _saving = true;
    notifyListeners();
    final yearsValue = int.tryParse(years.trim());
    final ok = await _session.saveProfile(
      fullName: fullName.trim(),
      phone: phone.trim(),
      headline: headline.trim(),
      bio: bio.trim(),
      specialty: specialty.trim(),
      city: city.trim(),
      yearsExperience: yearsValue,
    );
    _saving = false;
    notifyListeners();
    return ok;
  }
}
