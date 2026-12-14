import '../../../core/services/document_picker.dart';
import '../../../core/state/controller.dart';
import '../domain/entities/membership_plan.dart';
import '../domain/usecases/load_membership_offers.dart';

/// The memberships screen's state.
///
/// Two kinds of write live behind it now: the receipt upload and the pending
/// subscription row. Both go through use cases, so the screen never touches
/// Supabase and the demo build simply has none of them.
class MembershipsController extends Controller {
  MembershipsController(this._load, {UploadMembershipReceipt? upload, SubmitMembershipRequest? submit})
      : _upload = upload,
        _submit = submit;

  final LoadMembershipOffers? _load;
  final UploadMembershipReceipt? _upload;
  final SubmitMembershipRequest? _submit;

  MembershipOffers? _offers;

  MembershipOffers? get offers => _offers;
  bool get isDemo => _load == null || _upload == null || _submit == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _offers = await useCase();
    });
  }

  /// Stores the receipt and returns its path. Throws on failure so the
  /// confirmation screen can show the real error and claim nothing.
  Future<String> uploadReceipt(PickedDocument picked) async {
    final useCase = _upload;
    if (useCase == null) {
      throw StateError('no backend to upload to');
    }
    return useCase(bytes: picked.bytes, extension: picked.extension);
  }

  /// Creates the pending row, then re-reads so the memberships screen shows it
  /// as pending review rather than as a membership.
  Future<void> submitReceipt(MembershipPlan plan, String receiptPath) async {
    final useCase = _submit;
    if (useCase == null) {
      throw StateError('no backend to write to');
    }
    await useCase(plan: plan, receiptPath: receiptPath);
    await load();
  }
}
