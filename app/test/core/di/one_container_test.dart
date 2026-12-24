import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gym_app/core/di/container.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';
import 'package:gym_app/features/chat/presentation/chat_thread_cubit.dart';

/// The app had two names for one registry: a chat container and an auth
/// container, both `GetIt.instance`. These pin the single container so a third
/// name cannot appear quietly.
void main() {
  tearDown(resetAppContainer);

  test('one container, and both features register into it', () {
    registerFeatureModules();

    expect(identical(appContainer, GetIt.instance), isTrue);
    expect(appContainer.isRegistered<AuthCubit>(), isTrue);
    expect(appContainer.isRegistered<ChatThreadCubit>(), isTrue);
  });

  test('the modules can be registered twice without a duplicate error', () {
    registerFeatureModules();
    registerFeatureModules();

    expect(appContainer.isRegistered<AuthCubit>(), isTrue);
    expect(appContainer.isRegistered<ChatThreadCubit>(), isTrue);
  });

  test('resetting empties it', () async {
    registerFeatureModules();
    await resetAppContainer();

    expect(appContainer.isRegistered<AuthCubit>(), isFalse);
    expect(appContainer.isRegistered<ChatThreadCubit>(), isFalse);
  });
}
