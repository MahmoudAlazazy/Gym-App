import 'dart:typed_data';

import '../entities/membership_plan.dart';
import '../repositories/membership_repository.dart';

class LoadMembershipOffers {
  const LoadMembershipOffers(this._repository);

  final MembershipRepository _repository;

  Future<MembershipOffers> call() => _repository.load();
}

/// Sends a receipt for review: upload first, then the pending row that points at
/// it. Both steps happen before the screen can say it was sent.
class SubmitMembershipRequest {
  const SubmitMembershipRequest(this._repository);

  final MembershipRepository _repository;

  Future<void> call(
          {required MembershipPlan plan, required String receiptPath}) =>
      _repository.submit(plan: plan, receiptPath: receiptPath);
}

/// The upload step on its own, so the screen can show a failure before it claims
/// anything was sent.
class UploadMembershipReceipt {
  const UploadMembershipReceipt(this._repository);

  final MembershipRepository _repository;

  Future<String> call({required Uint8List bytes, required String extension}) =>
      _repository.uploadReceipt(bytes: bytes, extension: extension);
}

/// Ends a membership the client holds. The server closes it now, which is why
/// the screen asks before it calls this.
class CancelMembership {
  const CancelMembership(this._repository);

  final MembershipRepository _repository;

  Future<void> call(String id) => _repository.cancel(id);
}
