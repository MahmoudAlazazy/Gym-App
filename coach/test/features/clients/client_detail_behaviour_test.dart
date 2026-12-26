import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/clients/data/clients_repository.dart';
import 'package:fit_club_coach/features/clients/domain/client_detail.dart';
import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:fit_club_coach/features/clients/domain/nutrition_targets.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_cubit.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// One client whose targets a coach has to approve.
class _Clients implements ClientsRepository {
  _Clients({required this.suggested});

  CoachNutritionTarget? suggested;
  CoachNutritionTarget? approved;
  TargetNumbers? sent;

  @override
  Future<ClientDetail> loadDetail(String clientId) async => ClientDetail(
        client: CoachClient(id: clientId, fullName: 'Sara Ahmed'),
        targets: ClientTargets(approved: approved, suggested: suggested),
        upcoming: const [],
        recentDone: const [],
        recentMeals: const [],
      );

  @override
  Future<List<CoachClient>> loadClients() async => [CoachClient(id: 'c1', fullName: 'Sara Ahmed')];

  @override
  Future<void> removeMealPhoto(String clientId, String mealId) async {}

  @override
  Future<void> approveTargets(String clientId, TargetNumbers numbers) async {
    sent = numbers;
    approved = CoachNutritionTarget(
      id: 't2',
      energyKcal: numbers.energyKcal,
      proteinG: numbers.proteinG,
      carbG: numbers.carbG,
      fatG: numbers.fatG,
      fibreG: numbers.fibreG,
      source: 'coach',
      approvedAt: DateTime(2026, 12, 25),
    );
    suggested = null;
  }
}

void main() {
  testWidgets('a suggested target is shown, and approving it puts the client on it', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final repo = _Clients(
      suggested: const CoachNutritionTarget(
        id: 't1',
        energyKcal: 2100,
        proteinG: 140,
        carbG: 210,
        fatG: 70,
        source: 'suggested',
      ),
    );
    final cubit = ClientDetailCubit(repo, 'c1');
    addTearDown(cubit.close);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: ClientDetailScreen(clientId: 'c1', controller: cubit),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Sara Ahmed'), findsWidgets);
    expect(find.textContaining('2100'), findsWidgets);

    // The coach approves the suggestion the card is showing.
    final approved = await cubit.approveTargets(const TargetNumbers(
      energyKcal: 2100,
      proteinG: 140,
      carbG: 210,
      fatG: 70,
    ));
    await tester.pumpAndSettle();

    expect(approved, isTrue);
    expect(repo.sent?.energyKcal, 2100);
    // The page was read again, so the card shows the target he is on.
    expect(cubit.detail?.targets.approved?.energyKcal, 2100);
    expect(cubit.detail?.targets.suggested, isNull);
    expect(find.textContaining('2100'), findsWidgets);
  });
}
