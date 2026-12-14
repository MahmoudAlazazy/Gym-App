import '../../../core/services/avatar_picker.dart';
import '../../../core/state/controller.dart';
import '../../auth/domain/entities/app_user.dart';
import '../../auth/domain/usecases/auth_usecases.dart';
import '../../memberships/domain/entities/membership_plan.dart';
import '../../memberships/domain/usecases/load_membership_offers.dart';
import '../domain/repositories/avatar_repository.dart';

/// Who is signed in, the photo on his profile, the coach he is with and the plan
/// he holds. This app is the client's, so there is one page rather than two: a
/// coach account that signs in here sees the same client page, because coaching
/// lives in the coach app. A failed side read leaves that section out rather
/// than emptying the whole page.
class ProfileController extends Controller {
  ProfileController({
    this.loadCurrentUser,
    this.loadOffers,
    this.avatarRepository,
    this.picker = const AvatarPicker(),
  });

  final LoadCurrentUser? loadCurrentUser;
  final LoadMembershipOffers? loadOffers;
  final AvatarRepository? avatarRepository;
  final AvatarPicker picker;

  AppUser? _user;
  MembershipOffers? _offers;
  String? _avatarUrl;
  bool _photoFailed = false;

  AppUser? get user => _user;

  /// The photo to draw: the one just uploaded, or the one his profile carries.
  String? get avatarUrl => _avatarUrl ?? _user?.avatarUrl;

  String? get name => _user?.fullName;
  String? get phone => _user?.phone;

  /// The client's coach, from the membership he holds.
  String? get coachName => _offers?.active?.coachName ?? _offers?.coachName;
  ActiveMembership? get active => _offers?.active;

  /// True when there is no backend, so the screen says what it cannot do
  /// instead of offering an upload that would go nowhere.
  bool get isDemo => loadCurrentUser == null || avatarRepository == null;

  /// True only when a photo was attempted and failed, so a cancel stays quiet.
  bool get photoFailed => _photoFailed;

  Future<void> load() async {
    final useCase = loadCurrentUser;
    if (useCase == null) return;
    await run(() async {
      final user = await useCase();
      _user = user;
      _avatarUrl = user?.avatarUrl;
      if (user == null) return;
      // The side reads are best effort: one failing section must not blank the
      // page he came here to see.
      _offers = await _quietly(() => loadOffers?.call());
    });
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
    _photoFailed = false;
    notifyListeners();
    var saved = false;
    await run(() async {
      final picked = await picker.pick();
      if (picked == null) return;
      _avatarUrl =
          await repository.upload(bytes: picked.bytes, extension: picked.extension);
      saved = true;
    });
    if (!saved && failure != null) {
      _photoFailed = true;
      notifyListeners();
    }
    return saved;
  }
}
