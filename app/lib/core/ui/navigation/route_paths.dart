/// Every route path in the app, as plain constants.
///
/// One place, so a path is spelled once. A route module imports this file and
/// uses the names directly; AppRoutes re-exports them with a prefix so the
/// public names did not change.

const String splash = '/';
const String onboarding = '/onboarding';
const String formCheck = '/form-check';
const String notifications = '/notifications';
const String coaches = '/coaches';
const String coachProfile = '/coach-profile';
const String register = '/register';
const String signIn = '/sign-in';
const String auth = '/auth';
const String questionnaire = '/questionnaire';
const String home = '/home';
const String membershipDetail = '/memberships/detail';
const String clientPlans = '/memberships/plans';
const String profile = '/profile';
const String profileInfo = '/profile/info';
const String support = '/support';
const String terms = '/legal/terms';
const String privacy = '/legal/privacy';
const String licenses = '/legal/licenses';
const String yourPlan = '/plan';
const String weeklySchedule = '/plan/week';
const String progress = '/progress';
const String chat = '/chat';
const String workoutDetail = '/workout-detail';
const String targets = '/coach/client/targets';
const String workoutBuilder = '/coach/workout';
const String ownPlanBuilder = '/workouts/own';
const String mealLog = '/meals';
const String mealCheckIn = '/meals/check-in';
const String mealSearch = '/meals/search';

/// The server did not answer while the app was deciding where to open.
const String unreachable = '/unreachable';

/// A read that answered with something the app cannot use.
const String unexpected = '/unexpected';
const String journeyIntro = '/journey-intro';
const String registrationSuccess = '/registration-success';
const String verifyEmail = '/verify-email';
const String resetPassword = '/reset-password';
const String checkout = '/checkout';
const String credits = '/credits';
const String clientPlan = '/plan/client';
const String exerciseBrowse = '/exercises';
const String library = '/catalogue';
const String programs = '/programs';
const String exerciseDetail = '/exercises/detail';
const String exercisePicker = '/exercises/picker';
const String muscleMap = '/exercises/muscle-map';
const String pushDay = '/workouts/push-day';
const String screenIndex = '/screens';
