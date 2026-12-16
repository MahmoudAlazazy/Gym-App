import 'dart:typed_data';

import '../entities/membership_plan.dart';

/// What the client can subscribe to, and what he already has.
abstract interface class MembershipRepository {
  Future<MembershipOffers> load();

  /// Stores the transfer receipt and creates the client's pending subscription.
  /// Returns nothing: the row exists, the review has not happened, and no screen
  /// may say otherwise.
  Future<void> submit(
      {required MembershipPlan plan, required String receiptPath});

  /// Stores the receipt and returns the path the subscription row points at.
  Future<String> uploadReceipt(
      {required Uint8List bytes, required String extension});

  /// Cancels the membership by its row id. The server ends it now.
  Future<void> cancel(String id);
}
