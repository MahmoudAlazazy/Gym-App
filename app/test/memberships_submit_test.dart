import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/services/document_picker.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/domain/repositories/membership_repository.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_membership_offers.dart';
import 'package:gym_app/features/memberships/presentation/memberships_controller.dart';

/// The receipt goes up before the row is written, and a failed upload never
/// leaves a pending subscription behind. That order is the whole point: a row
/// that points at nothing would put an empty receipt in front of the reviewer.
class _FakeRepository implements MembershipRepository {
  _FakeRepository({this.uploadFails = false});

  final bool uploadFails;
  final List<String> calls = [];
  int loadCount = 0;

  @override
  Future<MembershipOffers> load() async {
    loadCount++;
    return const MembershipOffers(plans: []);
  }

  @override
  Future<String> uploadReceipt({required Uint8List bytes, required String extension}) async {
    calls.add('upload:$extension');
    if (uploadFails) throw StateError('storage said no');
    return 'client-id/receipt.$extension';
  }

  @override
  Future<void> submit({required MembershipPlan plan, required String receiptPath}) async {
    calls.add('submit:$receiptPath');
  }
}

const _plan = MembershipPlan(
  id: 'plan-1',
  coachId: 'coach-1',
  name: 'Pro',
  priceMinor: 129900,
  intervalMonths: 3,
);

final _picked = PickedDocument(
  name: 'receipt.jpg',
  extension: 'jpg',
  bytes: Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47]),
);

void main() {
  test('upload happens before the pending row, and the screen reloads', () async {
    final repo = _FakeRepository();
    final controller = MembershipsController(
      LoadMembershipOffers(repo),
      upload: UploadMembershipReceipt(repo),
      submit: SubmitMembershipRequest(repo),
    );

    final path = await controller.uploadReceipt(_picked);
    await controller.submitReceipt(_plan, path);

    expect(repo.calls, ['upload:jpg', 'submit:client-id/receipt.jpg']);
    expect(repo.loadCount, 1, reason: 'the pending card comes from a re-read');
  });

  test('a failed upload writes nothing', () async {
    final repo = _FakeRepository(uploadFails: true);
    final controller = MembershipsController(
      LoadMembershipOffers(repo),
      upload: UploadMembershipReceipt(repo),
      submit: SubmitMembershipRequest(repo),
    );

    await expectLater(controller.uploadReceipt(_picked), throwsA(isA<StateError>()));
    expect(repo.calls, ['upload:jpg']);
  });

  test('without a backend the controller is demo and refuses to pretend', () async {
    final controller = MembershipsController(null);
    expect(controller.isDemo, isTrue);
    await expectLater(controller.uploadReceipt(_picked), throwsA(isA<StateError>()));
  });
}
