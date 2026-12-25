import 'package:flutter/widgets.dart';

import '../../features/auth/data/api_coach_repository.dart';
import '../../features/auth/data/coach_repository.dart';
import '../../features/auth/di/auth_module.dart';
import '../../features/catalogue/data/api_catalogue_repository.dart';
import '../../features/catalogue/data/catalogue_repository.dart';
import '../../features/chat/data/api_chat_repository.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/chat/di/chat_module.dart';
import '../../features/clients/data/api_clients_repository.dart';
import '../../features/clients/data/clients_repository.dart';
import '../../features/clients/di/clients_module.dart';
import '../../features/coach_ai_analysis/data/api_analysis_repository.dart';
import '../../features/coach_ai_analysis/domain/analysis_repository.dart';
import '../../features/coach_onboarding/data/api_coach_application_repository.dart';
import '../../features/coach_onboarding/data/coach_application_repository.dart';
import '../../features/form_checks/data/api_form_checks_repository.dart';
import '../../features/form_checks/data/form_checks_repository.dart';
import '../../features/home/data/api_home_source.dart';
import '../../features/home/di/home_module.dart';
import '../../features/meals/data/api_meals_repository.dart';
import '../../features/meals/data/barcode_lookup.dart';
import '../../features/meals/data/meals_repository.dart';
import '../../features/meals/di/meals_module.dart';
import '../../features/memberships/data/api_memberships_repository.dart';
import '../../features/memberships/data/memberships_repository.dart';
import '../../features/programs/data/api_programs_repository.dart';
import '../../features/programs/data/programs_repository.dart';
import '../../features/programs/di/programs_module.dart';
import '../../features/sessions/data/api_assignments_repository.dart';
import '../../features/sessions/data/api_sessions_repository.dart';
import '../../features/sessions/data/assignments_repository.dart';
import '../../features/sessions/data/sessions_repository.dart';
import '../../features/sessions/di/sessions_module.dart';
import '../demo/demo_backend.dart';
import '../network/api_client.dart';
import '../network/api_config.dart';
import '../network/secure_token_store.dart';
import '../network/token_store.dart';
import '../session/session_expiry.dart';

/// Everything a screen needs to read or write, in one place.
///
/// With an API address the app talks to the FIT CLUB API; a build that asks for
/// the demo wiring gets repositories over sample rows that save nothing. That is
/// what lets the whole UI be reviewed on a machine with no backend, and it is
/// why every screen that shows demo rows carries the DEMO badge.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.coach,
    required this.application,
    required this.clients,
    required this.programs,
    required this.sessions,
    required this.assignments,
    required this.meals,
    required this.barcode,
    required this.chat,
    this.catalogue,
    this.formChecks,
    this.analysis,
    this.memberships,
    required this.demo,
    this.home,
    this.clock,
    required super.child,
  });

  final CoachRepository coach;

  /// The dashboard read when the API answers for it; null means the
  /// repositories answer, so a number never comes from two places.
  final ApiHomeSource? home;

  /// What "today" means for a screen that counts the day. Null is the wall
  /// clock; the demo scope passes the sample data's own clock, so a dashboard
  /// built around one fixed day does not empty itself the next morning.
  final DateTime Function()? clock;

  /// The coach's application to teach: what registration writes.
  final CoachApplicationRepository application;
  final ClientsRepository clients;
  final ProgramsRepository programs;
  final SessionsRepository sessions;
  final AssignmentsRepository assignments;
  final MealsRepository meals;
  final BarcodeLookup barcode;
  final ChatRepository chat;

  /// The exercise catalogue: names, muscles and pictures. Null when the app is
  /// on the demo backend, which has no catalogue to read.
  final CatalogueRepository? catalogue;

  /// The clips clients sent him. Null when the app is on the demo backend: the
  /// screen says so rather than offering an empty list that looks like none.
  final FormChecksRepository? formChecks;

  /// Where a clip's analysis and the coach's review of it are stored. Null in
  /// demo mode, where there is no server to store them on.
  final AnalysisRepository? analysis;

  /// His tiers, his clients' memberships and what he earned. Null on the demo
  /// backend, where there is no money to read.
  final MembershipsRepository? memberships;

  /// True when nothing is connected: reads come from sample rows and no write
  /// reaches a database.
  final bool demo;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  /// One place decides who answers for the account, the dashboard and the chat:
  /// the API, and nothing else.
  static CoachRepository _coachRepository() {
    // The one store the whole app shares: the API client writes the pair here
    // and the session flag reads it from the same object, so "am I signed in"
    // cannot disagree with the tokens that are actually on the device.
    final tokens = AppScope.tokens;
    return ApiCoachRepository(
      api: api,
      tokens: tokens,
    );
  }

  static ApiHomeSource? _homeSource() {
    if (!ApiConfig.isConfigured) return null;
    return ApiHomeSource(api);
  }

  /// Form checks live on the API only: the client app sends clips through it,
  /// so the coach reads the same rows there.
  static FormChecksRepository? _formChecksRepository() {
    if (!ApiConfig.isConfigured) return null;
    return ApiFormChecksRepository(api);
  }

  /// Analyses live on the same server as the clips: a coach reads and writes
  /// only his own, by the clip's id.
  static AnalysisRepository? _analysisRepository() {
    if (!ApiConfig.isConfigured) return null;
    return ApiAnalysisRepository(api);
  }

  static MembershipsRepository? _membershipsRepository() {
    if (!ApiConfig.isConfigured) return null;
    return ApiMembershipsRepository(api);
  }

  static CoachApplicationRepository _applicationRepository() {
    return ApiCoachApplicationRepository(api, tokens);
  }

  static SessionsRepository _sessionsRepository() {
    return ApiSessionsRepository(api);
  }

  static AssignmentsRepository _assignmentsRepository() {
    return ApiAssignmentsRepository(api);
  }

  static ProgramsRepository _programsRepository() {
    return ApiProgramsRepository(api);
  }

  static ClientsRepository _clientsRepository() {
    return ApiClientsRepository(api);
  }

  static MealsRepository _mealsRepository() {
    return ApiMealsRepository(api);
  }

  /// The account's repository, built the same way the scope builds it, so the
  /// container can hold the session before the widget tree exists.
  static CoachRepository coachRepository() => _coachRepository();

  /// The chat repository this build should use. Public so the chat feature's
  /// own container can be given the same one the scope holds, instead of
  /// building a second client that would read with a different token.
  static ChatRepository chatRepository() => _chatRepository();

  static ChatRepository _chatRepository() {
    return ApiChatRepository(api);
  }

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  /// The one token store every API client shares, so "am I signed in" has a
  /// single answer for the whole app.
  static final SessionAwareTokenStore tokens = SessionAwareTokenStore(SecureTokenStore());

  /// The API client every surface shares. One client, one store: a token saved
  /// by any screen is the token every other screen sees.
  ///
  /// Every repository in `live()` is built over this one, and nothing else
  /// constructs an `ApiClient`. That is what makes the refresh in
  /// `ApiClient._refreshOnce` a single refresh for the whole app: the guard is
  /// a field on the client, so a second client would be a second refresh, and
  /// ten screens on an expired token would fire ten of them.
  static ApiClient? _api;

  static ApiClient get api => _api ??= ApiClient(
        tokenStore: tokens,
        baseUrl: ApiConfig.normalizedBaseUrl,
        // A refresh that cannot happen clears the pair; this is how the session
        // hears about it on the spot instead of at the next launch.
        onSessionExpired: SessionExpiry.instance.announce,
      );

  /// Wires the real project when it is configured, the demo backend when it is
  /// not.
  factory AppScope.live({required Widget child}) {
    final coach = _coachRepository();
    final clients = _clientsRepository();
    final assignments = _assignmentsRepository();
    final meals = _mealsRepository();
    final home = _homeSource();
    registerAuthModule(authContainer, repository: coach);
    registerHomeModule(
      homeContainer,
      clients: clients,
      assignments: assignments,
      meals: meals,
      apiHome: home,
    );
    final chat = _chatRepository();
    final programs = _programsRepository();
    final sessions = _sessionsRepository();
    registerProgramsModule(programsContainer, repository: programs);
    registerMealsModule(mealsContainer, repository: meals);
    registerClientsModule(clientsContainer, repository: clients);
    registerChatModule(chatContainer, repository: chat);
    registerSessionsModule(sessionsContainer, repository: sessions);
    return AppScope(
      coach: coach,
      home: home,
      application: _applicationRepository(),
      clients: clients,
      programs: programs,
      sessions: sessions,
      assignments: assignments,
      meals: meals,
      barcode: OpenFoodFactsLookup(),
      chat: chat,
      catalogue: ApiConfig.isConfigured ? ApiCatalogueRepository(api) : null,
      formChecks: _formChecksRepository(),
      analysis: _analysisRepository(),
      memberships: _membershipsRepository(),
      demo: false,
      child: child,
    );
  }

  factory AppScope.demo({required Widget child, DemoBackend? backend}) {
    backend ??= DemoBackend();
    registerAuthModule(authContainer, repository: backend);
    registerHomeModule(
      homeContainer,
      clients: backend,
      assignments: backend,
      meals: backend,
      clock: () => backend!.clock,
    );
    registerProgramsModule(programsContainer, repository: backend);
    registerMealsModule(mealsContainer, repository: backend);
    registerClientsModule(clientsContainer, repository: backend);
    registerChatModule(chatContainer, repository: backend);
    registerSessionsModule(sessionsContainer, repository: backend);
    return AppScope(
      coach: backend,
      application: backend,
      clients: backend,
      programs: backend,
      sessions: backend,
      assignments: backend,
      meals: backend,
      barcode: backend,
      chat: backend,
      demo: true,
      // The sample rows are built around one fixed day, so the screens that
      // count "today" are given that same day.
      clock: () => backend!.clock,
      child: child,
    );
  }

  /// Picks the wiring for this build.
  ///
  /// The API is where the coach lives and its address has a default, so a plain
  /// `flutter run` on a fresh clone is live: nothing has to be created first.
  /// The demo wiring is for a build that was told to run without a server
  /// (`--dart-define=DEMO_BACKEND=true`), never a build that forgot its URL.
  static Widget forThisBuild({required Widget child}) {
    if (ApiConfig.useDemoBackend) return AppScope.demo(child: child);
    if (!ApiConfig.isConfigured) return AppScope.demo(child: child);
    return AppScope.live(child: child);
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      demo != oldWidget.demo || coach != oldWidget.coach;
}
