import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/features/meals/domain/entities/coach_meal.dart';
import 'package:gym_app/features/meals/domain/entities/meal_check_in_draft.dart';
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
    await tester
        .pumpWidget(_host(ChatScreen(onCheckInMeal: () => opened = true)));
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
    MealCheckInDraft? sent;
    await tester.pumpWidget(_host(MealCheckInScreen(
      initialSlot: MealSlot.dinner,
      onSend: (draft) => sent = draft,
    )));
    await tester.pump();
    // The calories field is the first on the screen, the notes field the last.
    await tester.enterText(find.byType(TextField).first, '550');
    await tester.enterText(find.byType(TextField).last, 'Post-workout lunch');
    await tester.pump();
    final send = find.text('Send Meal to Coach');
    expect(send, findsOneWidget, reason: 'no send button');
    await tester.tap(send);
    await tester.pump();
    expect(sent, isNotNull, reason: 'the send button wrote nothing');
    expect(sent!.slot, MealSlot.dinner);
    expect(sent!.note, 'Post-workout lunch');
    expect(sent!.calories, 550,
        reason: 'the calories the client typed did not arrive');
  });

  testWidgets('the photo the screen holds arrives at the save call',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    // A real 1x1 PNG: the photo card decodes what it is given.
    final photo = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
    MealCheckInDraft? sent;
    await tester.pumpWidget(_host(MealCheckInScreen(
      photoBytes: photo,
      onSend: (draft) => sent = draft,
    )));
    await tester.pump();
    await tester.tap(find.text('Send Meal to Coach'));
    await tester.pump();
    expect(sent, isNotNull);
    expect(sent!.photoBytes, isNotNull, reason: 'the photo was dropped');
    expect(sent!.photoBytes!.length, photo.length);
    expect(sent!.photoBytes, photo);
  });

  testWidgets('picking a library meal fills the name and the calories',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    MealCheckInDraft? sent;
    await tester.pumpWidget(_host(MealCheckInScreen(
      library: const [
        CoachMeal(
            id: 'm1',
            coachId: 'c1',
            nameEn: 'Grilled chicken',
            nameAr: 'فراخ مشوية',
            kcal: 165),
      ],
      onSend: (draft) => sent = draft,
    )));
    await tester.pump();
    await tester.tap(find.text('فراخ مشوية · 165'));
    await tester.pump();
    await tester.tap(find.text('Send Meal to Coach'));
    await tester.pump();
    expect(sent, isNotNull);
    expect(sent!.libraryMealId, 'm1');
    expect(sent!.calories, 165,
        reason: 'the library calories did not fill the field');
    expect(sent!.note, 'فراخ مشوية');
  });
}
