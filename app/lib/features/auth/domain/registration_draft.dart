import '../../onboarding/domain/entities/goal_profile.dart';

/// What a new client has typed so far, held on the phone until the last step.
///
/// Registration is one flow, not two. The name, address and password wait here
/// while the questionnaire runs, and the account is created only when the last
/// step is submitted, so an attempt that stops halfway leaves no user behind on
/// the server. It lives for one journey: it is cleared the moment the account
/// exists, and a failed attempt keeps it so the person does not retype anything.
class RegistrationDraft {
  String fullName = '';
  String email = '';
  String password = '';
  GoalAnswers answers = const GoalAnswers();

  bool get hasCredentials =>
      fullName.trim().isNotEmpty && email.trim().isNotEmpty && password.isNotEmpty;

  void keep({required String fullName, required String email, required String password}) {
    this.fullName = fullName.trim();
    this.email = email.trim();
    this.password = password;
  }

  void keepAnswers(GoalAnswers value) => answers = value;

  void clear() {
    fullName = '';
    email = '';
    password = '';
    answers = const GoalAnswers();
  }
}
