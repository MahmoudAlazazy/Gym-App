import 'dart:typed_data';

import '../../domain/entities/membership_plan.dart';

/// What a membership source has to answer, whoever is behind it.
///
/// A client sees the tiers his coach sells, sends a receipt, and waits: he
/// cannot activate himself, and nothing here approves anything.
abstract interface class MembershipDataSource {
  Future<MembershipOffers> load();

  Future<void> cancel(String id);

  Future<String> uploadReceipt({
    required Uint8List bytes,
    required String extension,
  });

  Future<void> submit({
    required MembershipPlan plan,
    required String receiptPath,
  });
}
