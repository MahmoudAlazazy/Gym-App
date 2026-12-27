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
import '../../features/form_checks/di/form_checks_module.dart';
import '../../features/home/data/api_home_source.dart';
import '../../features/home/di/home_module.dart';
import '../../features/meals/data/api_meals_repository.dart';
import '../../features/meals/data/barcode_lookup.dart';
import '../../features/meals/data/meals_repository.dart';
import '../../features/meals/di/meals_module.dart';
import '../../features/nutrition/di/nutrition_module.dart';
import '../../features/memberships/data/api_memberships_repository.dart';
import '../../features/memberships/data/memberships_repository.dart';
import '../../features/memberships/di/memberships_module.dart';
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
///
/// The scope is also the app's composition root: the token store, the one API
/// client and the expiry announcement are built here, held by this widget, and
/// handed to the features. None of them is static, so two apps in one process
/// (a test run, a second engine) never share a token, a client or a stream.
class AppScope extends InheritedWidget {
  AppScope({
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
    this.expiry,
    this.api,
    this.tokens,
    this.home,
    this.clock,
    required super.child,
  }) {
    _wireContainers();
  }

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

  /// The one API client this build owns. Null on the demo backend.
  final ApiClient? api;

  /// The one token store this build owns, so "am I signed in" has a single
  /// answer. Null on the demo backend, which has no tokens.
  final TokenStore? tokens;

  /// Where a refresh that cannot happen is announced. One per app, handed to
  /// the client that announces it and to the session that listens. Null when a
  /// test built the scope without one.
  final SessionExpiry? expiry;

  /// Fills each feature's container from this scope.
  ///
  /// It runs here, not in [live] or [demo], because a scope built by hand (a
  /// test mounting one screen) is still a scope: the containers must hold the
  /// repositories of the scope above the screen, or the screen would ask a
  /// container that was never filled.
  void _wireContainers() {
    registerAuthModule(
      authContainer,
      repository: coach,
      expired: expiry?.onExpired ?? const Stream<void>.empty(),
      application: application,
    );
    registerHomeModule(
      homeContainer,
      clients: clients,
      assignments: assignments,
      meals: meals,
      apiHome: home,
      clock: clock,
    );
    registerProgramsModule(
      programsContainer,
      repository: programs,
      sessions: sessions,
      catalogue: catalogue,
    );
    registerMealsModule(mealsContainer, repository: meals, barcode: barcode);
    registerClientsModule(clientsContainer, repository: clients);
    registerChatModule(chatContainer, repository: chat);
    registerSessionsModule(sessionsContainer, repository: sessions, assignments: assignments);
    registerMembershipsModule(membershipsContainer, repository: memberships);
    registerFormChecksModule(formChecksContainer, repository: formChecks, analysis: analysis);
    registerNutritionModule(nutritionContainer, api: api);
  }

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  /// Wires the real project.
  factory AppScope.live({required Widget child}) {
    // The one store the whole app shares: the API client writes the pair here
    // and the session flag reads it from the same object, so "am I signed in"
    // cannot disagree with the tokens that are actually on the device.
    final tokens = SessionAwareTokenStore(SecureTokenStore());
    final expiry = SessionExpiry();
    // One client, one store: a token saved by any screen is the token every
    // other screen sees, and the refresh guard is a field on this client, so
    // ten screens on an expired token cause one refresh and not ten.
    final api = ApiClient(
      tokenStore: tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
      // A refresh that cannot happen clears the pair; this is how the session
      // hears about it on the spot instead of at the next launch.
      onSessionExpired: expiry.announce,
    );

    final coach = ApiCoachRepository(api: api, tokens: tokens);
    final clients = ApiClientsRepository(api);
    final assignments = ApiAssignmentsRepository(api);
    final meals = ApiMealsRepository(api);
    final home = ApiHomeSource(api);
    final chat = ApiChatRepository(api);
    final programs = ApiProgramsRepository(api);
    final sessions = ApiSessionsRepository(api);


    return AppScope(
      coach: coach,
      home: home,
      application: ApiCoachApplicationRepository(api, tokens),
      clients: clients,
      programs: programs,
      sessions: sessions,
      assignments: assignments,
      meals: meals,
      barcode: OpenFoodFactsLookup(),
      chat: chat,
      catalogue: ApiCatalogueRepository(api),
      formChecks: ApiFormChecksRepository(api),
      analysis: ApiAnalysisRepository(api),
      memberships: ApiMembershipsRepository(api),
      demo: false,
      api: api,
      tokens: tokens,
      expiry: expiry,
      child: child,
    );
  }

  factory AppScope.demo({required Widget child, DemoBackend? backend}) {
    backend ??= DemoBackend();
    final expiry = SessionExpiry();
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
      expiry: expiry,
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
