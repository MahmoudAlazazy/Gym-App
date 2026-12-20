import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/home/data/datasources/home_data_source.dart';
import 'package:gym_app/features/home/data/repositories/home_repository_impl.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/plan/data/datasources/week_plan_data_source.dart';
import 'package:gym_app/features/plan/data/repositories/week_plan_repository_impl.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/profile/data/datasources/avatar_data_source.dart';
import 'package:gym_app/features/profile/data/repositories/avatar_repository_impl.dart';
import 'package:gym_app/features/progress/data/datasources/progress_data_source.dart';
import 'package:gym_app/features/progress/data/repositories/progress_repository_impl.dart';
import 'package:gym_app/features/progress/domain/entities/progress_summary.dart';

/// A coded failure from the API reaches the screen as itself. Wrapping it into
/// `unknown` would make every screen say the generic sentence, and a screen that
/// cannot tell `email_not_verified` from a dead connection cannot help anybody.
class _ThrowsHome implements HomeDataSource {
  _ThrowsHome(this.error);
  final Object error;
  @override
  Future<HomeOverview> load({required DateTime today}) async => throw error;
}

class _ThrowsPlan implements WeekPlanDataSource {
  _ThrowsPlan(this.error);
  final Object error;
  @override
  Future<WeekPlan?> current({required DateTime today}) async => throw error;
}

class _ThrowsProgress implements ProgressDataSource {
  _ThrowsProgress(this.error);
  final Object error;
  @override
  Future<ProgressSummary> load() async => throw error;
}

class _ThrowsAvatar implements AvatarDataSource {
  _ThrowsAvatar(this.error);
  final Object error;
  @override
  Future<String> upload(
          {required Uint8List bytes, required String extension}) async =>
      throw error;
}

void main() {
  const coded = AppException('Email not verified.', code: 'email_not_verified');
  final today = DateTime(2026, 1, 1);

  Future<AppException> failureOf(Future<Object?> Function() run) async {
    try {
      await run();
    } on AppException catch (e) {
      return e;
    }
    fail('nothing was thrown');
  }

  test('home keeps the server code', () async {
    final e = await failureOf(
        () => HomeRepositoryImpl(_ThrowsHome(coded)).load(today: today));
    expect(e.code, 'email_not_verified');
    expect(e.message, 'Email not verified.');
  });

  test('week plan keeps the server code', () async {
    final e = await failureOf(
        () => WeekPlanRepositoryImpl(_ThrowsPlan(coded)).current(today: today));
    expect(e.code, 'email_not_verified');
  });

  test('progress keeps the server code', () async {
    final e = await failureOf(
        () => ProgressRepositoryImpl(_ThrowsProgress(coded)).load());
    expect(e.code, 'email_not_verified');
  });

  test('avatar keeps the server code', () async {
    final e = await failureOf(() => AvatarRepositoryImpl(_ThrowsAvatar(coded))
        .upload(bytes: Uint8List(0), extension: 'png'));
    expect(e.code, 'email_not_verified');
  });

  test('a failure that is not the app\'s becomes unknown', () async {
    final e = await failureOf(() =>
        HomeRepositoryImpl(_ThrowsHome(StateError('boom'))).load(today: today));
    expect(e.code, 'unknown');
  });
}
