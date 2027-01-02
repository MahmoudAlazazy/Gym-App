// The plan routes.

import '../../../di/service_locator.dart';

import 'package:go_router/go_router.dart';
import '../../../../features/plan/presentation/client_plan_host.dart';
import '../../../../features/programs/presentation/routine_presets.dart';
import '../../../../features/programs/presentation/screens/programs_screen.dart';
import '../../../../features/plan/presentation/screens/weekly_schedule_screen.dart';
import '../../../../features/plan/presentation/week_plan_cubit.dart';
import '../nav_support.dart';

import '../../../../features/catalogue/presentation/screens/all_exercises_screen.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get planRoutes => {
      // The ready-made programs. Reached from the plan tab's empty state, which
      // is the only place it belongs: a client with a coach-made plan does not
      // see it.
      programs: (context) => ProgramsScreen(
            browse: ServiceLocator.browsePrograms,
            // A routine tile is a filter over the exercise library, so it opens
            // the library already narrowed rather than a screen of its own.
            onRoutine: (RoutinePreset preset) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AllExercisesScreen(
                  browse: ServiceLocator.browseCatalogue,
                  favourites: ServiceLocator.favourites,
                  filterValues: ServiceLocator.catalogueFilters,
                  count: ServiceLocator.catalogueCount,
                  initialEquipment: preset.equipment,
                  initialBodyPart: preset.bodyPart,
                ),
              ),
            ),
          ),
      // The week as a strip of days over the day's sessions, each with the
      // picture of the movement it opens with.
      weeklySchedule: (context) => StableController<WeekPlanCubit>(
            create: () => WeekPlanCubit(ServiceLocator.loadWeekPlan),
            builder: (context, controller) => WeeklyScheduleScreen(
              controller: controller,
              onOpenSession: (session) {
                final id = session.assignmentId;
                if (id == null || id.isEmpty) return;
                context.push(workoutDetail, extra: WorkoutArgs(id));
              },
            ),
          ),
      yourPlan: (context) => StableController<WeekPlanCubit>(
            create: () => WeekPlanCubit(ServiceLocator.loadWeekPlan),
            builder: (context, controller) => YourPlanScreen(
              controller: controller,
              onOpenSession: (session) {
                final id = session.assignmentId;
                if (id == null || id.isEmpty) return;
                context.push(workoutDetail, extra: WorkoutArgs(id));
              },
              // No plan from a coach, and nothing of his own: the way into the
              // builder, and the week read again when it closes.
              onBuildOwn: () async {
                await context.push(ownPlanBuilder);
                await controller.load();
              },
            ),
          ),
      clientPlan: (context) => ClientPlanHost(
            loadWeek: ServiceLocator.loadWeekPlan,
            onOpenSession: (session) {
              if (session.assignmentId.isEmpty) return;
              context.push(workoutDetail,
                  extra: WorkoutArgs(session.assignmentId));
            },
          ),
    };
