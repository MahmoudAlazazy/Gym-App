import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
import '../config/app_config.dart';
import '../demo/demo_backend.dart';
import '../network/api_client.dart';
import '../network/api_config.dart';
import '../network/secure_token_store.dart';
import '../network/token_store.dart';

/// Everything a screen needs to read or write, in one place.
///
/// With Supabase configured the app talks to the project; without it every
/// repository is the demo one, which holds sample rows and saves nothing. That
/// is what lets the whole UI be reviewed on a machine with no backend, and it
/// is why every screen that shows demo rows carries the DEMO badge.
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
  /// the API when a base URL is configured, Supabase when not.
  static CoachRepository _coachRepository(SupabaseClient? client) {
    if (!ApiConfig.isConfigured) return SupabaseCoachRepository(client!);
    // The one store the whole app shares: the API client writes the pair here
    // and the session flag reads it from the same object, so "am I signed in"
    // cannot disagree with the tokens that are actually on the device.
    final tokens = AppScope.tokens;
    return ApiCoachRepository(
      api: ApiClient(tokenStore: tokens, baseUrl: ApiConfig.normalizedBaseUrl),
      tokens: tokens,
    );
  }

  static ApiHomeSource? _homeSource() {
    if (!ApiConfig.isConfigured) return null;
    return ApiHomeSource(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  /// Form checks have no Supabase twin: the client app sends clips through the
  /// API, so the coach reads the same rows there.
  static FormChecksRepository? _formChecksRepository() {
    if (!ApiConfig.isConfigured) return null;
    return ApiFormChecksRepository(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  /// Analyses live on the same server as the clips: a coach reads and writes
  /// only his own, by the clip's id.
  static AnalysisRepository? _analysisRepository() {
    if (!ApiConfig.isConfigured) return null;
    return ApiAnalysisRepository(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  static MembershipsRepository? _membershipsRepository() {
    if (!ApiConfig.isConfigured) return null;
    return ApiMembershipsRepository(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  static CoachApplicationRepository _applicationRepository(SupabaseClient? client) {
    if (!ApiConfig.isConfigured) return SupabaseCoachApplicationRepository(client!);
    return ApiCoachApplicationRepository(
      ApiClient(tokenStore: tokens, baseUrl: ApiConfig.normalizedBaseUrl),
      tokens,
    );
  }

  static SessionsRepository _sessionsRepository(SupabaseClient? client) {
    if (!ApiConfig.isConfigured) return SupabaseSessionsRepository(client!);
    return ApiSessionsRepository(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  static AssignmentsRepository _assignmentsRepository(SupabaseClient? client) {
    if (!ApiConfig.isConfigured) return SupabaseAssignmentsRepository(client!);
    return ApiAssignmentsRepository(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  static ProgramsRepository _programsRepository(SupabaseClient? client) {
    if (!ApiConfig.isConfigured) return SupabaseProgramsRepository(client!);
    return ApiProgramsRepository(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  static ClientsRepository _clientsRepository(SupabaseClient? client) {
    if (!ApiConfig.isConfigured) return SupabaseClientsRepository(client!);
    return ApiClientsRepository(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  static MealsRepository _mealsRepository(SupabaseClient? client) {
    if (!ApiConfig.isConfigured) return SupabaseMealsRepository(client!);
    return ApiMealsRepository(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  /// The chat repository this build should use. Public so the chat feature's
  /// own container can be given the same one the scope holds, instead of
  /// building a second client that would read with a different token.
  /// The account's repository, built the same way the scope builds it, so the
  /// container can hold the session before the widget tree exists.
  static CoachRepository coachRepository() => _coachRepository(
      AppConfig.isConfigured ? Supabase.instance.client : null);

  static ChatRepository chatRepository() => _chatRepository(
      AppConfig.isConfigured ? Supabase.instance.client : null);

  static ChatRepository _chatRepository(SupabaseClient? client) {
    if (!ApiConfig.isConfigured) return SupabaseChatRepository(client!);
    return ApiChatRepository(ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));
  }

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  /// The one token store every API client shares, so "am I signed in" has a
  /// single answer for the whole app.
  static final SessionAwareTokenStore tokens = SessionAwareTokenStore(SecureTokenStore());

  /// The API client every surface shares. One client, one store: a token saved
  /// by any screen is the token every other screen sees.
  static ApiClient? _api;

  static ApiClient get api => _api ??= ApiClient(tokenStore: tokens, baseUrl: ApiConfig.normalizedBaseUrl);

  /// Wires the real project when it is configured, the demo backend when it is
  /// not.
  factory AppScope.live(SupabaseClient? client, {required Widget child}) {
    final coach = _coachRepository(client);
    final clients = _clientsRepository(client);
    final assignments = _assignmentsRepository(client);
    final meals = _mealsRepository(client);
    final home = _homeSource();
    registerAuthModule(authContainer, repository: coach);
    registerHomeModule(
      homeContainer,
      clients: clients,
      assignments: assignments,
      meals: meals,
      apiHome: home,
    );
    final chat = _chatRepository(client);
    final programs = _programsRepository(client);
    final sessions = _sessionsRepository(client);
    registerProgramsModule(programsContainer, repository: programs);
    registerMealsModule(mealsContainer, repository: meals);
    registerClientsModule(clientsContainer, repository: clients);
    registerChatModule(chatContainer, repository: chat);
    registerSessionsModule(sessionsContainer, repository: sessions);
    return AppScope(
      coach: coach,
      home: home,
      application: _applicationRepository(client),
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
  /// The Supabase client is only for the repositories that still read the old
  /// project, and it exists only when those credentials are present. The demo
  /// wiring is for a build with neither.
  static Widget forThisBuild({required Widget child}) {
    final client = AppConfig.isConfigured ? Supabase.instance.client : null;
    if (!ApiConfig.isConfigured && client == null) return AppScope.demo(child: child);
    return AppScope.live(client, child: child);
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      demo != oldWidget.demo || coach != oldWidget.coach;
}
