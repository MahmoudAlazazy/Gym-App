import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/services/document_picker.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_detail_screen.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The receipt goes up before the pending row is written, and a failed upload
/// never leaves a pending subscription behind. That order is the whole point: a
/// row that points at nothing would put an empty receipt in front of the coach.
void main() {
  const plan = MembershipPlan(
    id: 'plan-1',
    coachId: 'coach-1',
    name: 'Pro',
    priceMinor: 129900,
    intervalMonths: 3,
    features: ['12 sessions'],
  );

  final picked = PickedDocument(
    name: 'receipt.jpg',
    extension: 'jpg',
    // A real 1x1 PNG: the receipt preview decodes the bytes it is given.
    bytes: Uint8List.fromList(const [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x48,
      0x44,
      0x52,
      0x00,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x01,
      0x08,
      0x06,
      0x00,
      0x00,
      0x00,
      0x1F,
      0x15,
      0xC4,
      0x89,
      0x00,
      0x00,
      0x00,
      0x0A,
      0x49,
      0x44,
      0x41,
      0x54,
      0x78,
      0x9C,
      0x63,
      0x00,
      0x01,
      0x00,
      0x00,
      0x05,
      0x00,
      0x01,
      0x0D,
      0x0A,
      0x2D,
      0xB4,
      0x00,
      0x00,
      0x00,
      0x00,
      0x49,
      0x45,
      0x4E,
      0x44,
      0xAE,
      0x42,
      0x60,
      0x82,
    ]),
  );

  Future<void> shoot(
    WidgetTester tester, {
    required List<String> calls,
    required Future<String> Function(PickedDocument) upload,
    required Future<void> Function(MembershipPlan, String) submit,
  }) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('en'), Locale('ar')],
      home: MembershipDetailScreen(
        coachName: 'Ahmed Shawky',
        plans: const [plan],
        onPickDocument: () async => picked,
        onUploadReceipt: upload,
        onSubmit: submit,
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('the receipt goes up before the pending row is written',
      (tester) async {
    final calls = <String>[];
    await shoot(
      tester,
      calls: calls,
      upload: (p) async {
        calls.add('upload:${p.extension}');
        return 'client-1/receipt.${p.extension}';
      },
      submit: (chosen, path) async {
        calls.add('submit:${chosen.id}:$path');
      },
    );

    await tester.tap(find.text('Upload the receipt picture'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    expect(calls, ['upload:jpg', 'submit:plan-1:client-1/receipt.jpg']);
    expect(find.text('Request sent'), findsOneWidget,
        reason: 'the screen says what happened, and no more than that');
  });

  testWidgets('a failed upload writes nothing and says so', (tester) async {
    final calls = <String>[];
    await shoot(
      tester,
      calls: calls,
      upload: (p) async {
        calls.add('upload:${p.extension}');
        throw StateError('storage said no');
      },
      submit: (chosen, path) async {
        calls.add('submit:${chosen.id}:$path');
      },
    );

    await tester.tap(find.text('Upload the receipt picture'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    expect(calls, ['upload:jpg'],
        reason: 'no pending row without a stored receipt');
    expect(find.text('Request sent'), findsNothing);
    expect(find.textContaining('Could not send the request.'), findsOneWidget);
  });

  testWidgets('a request without a receipt is refused before anything is sent',
      (tester) async {
    final calls = <String>[];
    await shoot(
      tester,
      calls: calls,
      upload: (p) async {
        calls.add('upload:${p.extension}');
        return 'client-1/receipt.${p.extension}';
      },
      submit: (chosen, path) async {
        calls.add('submit:${chosen.id}:$path');
      },
    );

    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    expect(calls, isEmpty);
    expect(find.text('Pick the receipt picture first.'), findsOneWidget);
  });
}
