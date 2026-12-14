import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/data/coach_repository.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/clients/data/clients_repository.dart';
import '../../features/coach_onboarding/data/coach_application_repository.dart';
import '../../features/meals/data/barcode_lookup.dart';
import '../../features/meals/data/meals_repository.dart';
import '../../features/programs/data/programs_repository.dart';
import '../../features/sessions/data/assignments_repository.dart';
import '../../features/sessions/data/sessions_repository.dart';
import '../config/app_config.dart';
import '../demo/demo_backend.dart';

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
    required this.demo,
    required super.child,
  });

  final CoachRepository coach;

  /// The coach's application to teach: what registration writes.
  final CoachApplicationRepository application;
  final ClientsRepository clients;
  final ProgramsRepository programs;
  final SessionsRepository sessions;
  final AssignmentsRepository assignments;
  final MealsRepository meals;
  final BarcodeLookup barcode;
  final ChatRepository chat;

  /// True when nothing is connected: reads come from sample rows and no write
  /// reaches a database.
  final bool demo;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  /// Wires the real project when it is configured, the demo backend when it is
  /// not.
  factory AppScope.live(SupabaseClient client, {required Widget child}) {
    return AppScope(
      coach: SupabaseCoachRepository(client),
      application: SupabaseCoachApplicationRepository(client),
      clients: SupabaseClientsRepository(client),
      programs: SupabaseProgramsRepository(client),
      sessions: SupabaseSessionsRepository(client),
      assignments: SupabaseAssignmentsRepository(client),
      meals: SupabaseMealsRepository(client),
      barcode: OpenFoodFactsLookup(),
      chat: SupabaseChatRepository(client),
      demo: false,
      child: child,
    );
  }

  factory AppScope.demo({required Widget child, DemoBackend? backend}) {
    backend ??= DemoBackend();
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
      child: child,
    );
  }

  /// Picks the wiring for this build.
  static Widget forThisBuild({required Widget child}) {
    if (!AppConfig.isConfigured) return AppScope.demo(child: child);
    return AppScope.live(Supabase.instance.client, child: child);
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      demo != oldWidget.demo || coach != oldWidget.coach;
}
