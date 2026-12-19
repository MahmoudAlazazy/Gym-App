import 'package:get_it/get_it.dart';

import '../../../core/di/service_locator.dart';
import '../domain/registration_draft.dart';
import '../domain/usecases/auth_usecases.dart';
import '../../onboarding/domain/usecases/goal_usecases.dart';
import '../presentation/auth_cubit.dart';
import '../presentation/registration_cubit.dart';

/// The auth feature's own registrations.
///
/// The rest of the app still builds its use cases through the service locator;
/// the auth feature is moving onto the container one piece at a time, and this
/// is the piece that owns the cubits every auth screen reads.
///
/// The session is one object for the whole app, so a sign-in on one screen is
/// the same session the next screen sees. A registration belongs to one journey,
/// so it is built fresh for the journey that asks for it.
void registerAuthModule(GetIt getIt) {
  _put<LoadCurrentUser>(getIt, ServiceLocator.loadCurrentUser);
  _put<SignIn>(getIt, ServiceLocator.signIn);
  _put<SignUp>(getIt, ServiceLocator.signUp);
  _put<SignOut>(getIt, ServiceLocator.signOut);
  _put<VerifyEmail>(getIt, ServiceLocator.verifyEmail);
  _put<ResendVerification>(getIt, ServiceLocator.resendVerification);
  _put<ForgotPassword>(getIt, ServiceLocator.forgotPassword);
  _put<ResetPassword>(getIt, ServiceLocator.resetPassword);
  _put<RegistrationDraft>(getIt, ServiceLocator.registrationDraft);
  _put<SaveGoalAnswers>(getIt, ServiceLocator.saveGoalAnswers);

  if (getIt.isRegistered<AuthCubit>()) getIt.unregister<AuthCubit>();
  getIt.registerLazySingleton<AuthCubit>(
    () => AuthCubit(
      loadCurrentUser: _of<LoadCurrentUser>(getIt),
      signIn: _of<SignIn>(getIt),
      signUp: _of<SignUp>(getIt),
      signOut: _of<SignOut>(getIt),
      verifyEmail: _of<VerifyEmail>(getIt),
      resendVerification: _of<ResendVerification>(getIt),
      forgotPassword: _of<ForgotPassword>(getIt),
      resetPassword: _of<ResetPassword>(getIt),
    ),
  );

  if (getIt.isRegistered<RegistrationCubit>()) {
    getIt.unregister<RegistrationCubit>();
  }
  getIt.registerFactory<RegistrationCubit>(
    () => RegistrationCubit(
      auth: getIt<AuthCubit>(),
      draft: _of<RegistrationDraft>(getIt) ?? RegistrationDraft(),
      saveAnswers: _of<SaveGoalAnswers>(getIt),
    ),
  );
}

/// The auth feature's one container.
final GetIt authContainer = GetIt.instance;

void _put<T extends Object>(GetIt getIt, T? value) {
  if (value == null) return;
  if (getIt.isRegistered<T>()) getIt.unregister<T>();
  getIt.registerSingleton<T>(value);
}

T? _of<T extends Object>(GetIt getIt) =>
    getIt.isRegistered<T>() ? getIt<T>() : null;
