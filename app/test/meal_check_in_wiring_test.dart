import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/features/meals/domain/entities/meal_entry.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_check_in_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: child,
    );

void main() {
  testWidgets('the coach chat has a meal check-in button that opens it',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    var opened = false;
    await tester.pumpWidget(_host(ChatScreen(onCheckInMeal: () => opened = true)));
    await tester.pump();
    final button = find.byIcon(Icons.restaurant_outlined);
    expect(button, findsOneWidget, reason: 'no meal button in the chat header');
    await tester.tap(button);
    await tester.pump();
    expect(opened, isTrue, reason: 'the meal button did not open the check-in');
  });

  testWidgets('sending a meal calls the save path with the slot and the note',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    (MealSlot, String)? sent;
    await tester.pumpWidget(_host(MealCheckInScreen(
      initialSlot: MealSlot.dinner,
      onSend: (slot, note) => sent = (slot, note),
    )));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Post-workout lunch');
    await tester.pump();
    final send = find.text('Send Meal to Coach');
    expect(send, findsOneWidget, reason: 'no send button');
    await tester.tap(send);
    await tester.pump();
    expect(sent, isNotNull, reason: 'the send button wrote nothing');
    expect(sent!.$1, MealSlot.dinner);
    expect(sent!.$2, 'Post-workout lunch');
  });
}
