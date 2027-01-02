import 'dart:async';
import '../session/session_holder.dart';
import '../../core/push/push_registrar.dart';
import '../../core/network/api_cache.dart';
import '../../core/network/api_cache_store.dart';
import '../../core/network/api_client.dart';
import '../../features/plan/data/datasources/api_programme_source.dart';
import '../../features/workouts/data/datasources/api_own_workout_source.dart';
import '../../features/workouts/data/datasources/api_session_source.dart';
import '../../features/workouts/data/pending_set_queue.dart';
import '../../core/network/api_config.dart';
import '../../core/network/secure_token_store.dart';
import '../../core/network/token_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/data/datasources/auth_api_data_source.dart';
import '../../features/workouts/data/datasources/api_workout_detail_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/registration_draft.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/catalogue/data/datasources/api_catalogue_data_source.dart';
import '../../features/catalogue/data/repositories/catalogue_repository_impl.dart';
import '../../features/catalogue/domain/repositories/catalogue_repository.dart';
import '../../features/catalogue/domain/usecases/browse_catalogue.dart';
import '../../features/catalogue/domain/usecases/load_catalogue_filters.dart';
import '../../features/programs/data/datasources/api_program_catalogue_data_source.dart';
import '../../features/programs/data/repositories/program_catalogue_repository_impl.dart';
import '../../features/programs/domain/repositories/program_catalogue_repository.dart';
import '../../features/programs/domain/usecases/browse_programs.dart';
import '../../features/chat/data/datasources/api_chat_source.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/chat/domain/usecases/chat_usecases.dart';
import '../../features/coaches/data/datasources/api_coach_data_source.dart';
import '../../features/coaches/data/repositories/coach_directory_repository_impl.dart';
import '../../features/coaches/domain/repositories/coach_directory_repository.dart';
import '../../features/coaches/domain/usecases/load_coaches.dart';
import '../../features/credits/data/datasources/api_attribution_data_source.dart';
import '../../features/credits/domain/usecases/load_attributions.dart';
import '../../features/credits/domain/repositories/attribution_repository.dart';
import '../../features/form_check/analysis/data/analysis_pipeline.dart';
import '../../features/form_check/analysis/data/pose_detector.dart';
import '../../features/form_check/analysis/data/video_frame_source.dart';
import '../../features/form_check/analysis/presentation/form_check_analysis_cubit.dart';
import '../../features/form_check/data/datasources/api_form_check_gateway.dart';
import '../../features/form_check/data/repositories/form_check_repository_impl.dart';
import '../../features/form_check/domain/repositories/form_check_repository.dart';
import '../../features/form_check/domain/usecases/form_check_usecases.dart';
import '../../features/form_check/domain/usecases/send_form_check_clip.dart';
import '../../features/home/data/datasources/api_home_data_source.dart';
import '../../features/home/data/repositories/home_repository_impl.dart';
import '../../features/home/domain/repositories/home_repository.dart';
import '../../features/home/domain/usecases/load_home_overview.dart';
import '../../features/meals/data/datasources/api_meal_data_source.dart';
import '../../features/catalogue/data/datasources/api_favourites_source.dart';
import '../../features/meals/data/datasources/api_food_search.dart';
import '../../features/meals/data/repositories/meal_repository_impl.dart';
import '../../features/home/data/api_water_repository.dart';
import '../../features/home/data/water_reminder.dart';
import '../../features/nutrition/data/api_nutrition_repository.dart';
import '../../features/meals/domain/repositories/meal_repository.dart';
import '../../features/meals/domain/usecases/meal_usecases.dart';
import '../../features/memberships/data/datasources/api_coach_plans_source.dart';
import '../../features/memberships/data/datasources/api_client_plan_source.dart';
import '../../features/memberships/data/datasources/api_payment_destinations_source.dart';
import '../../features/memberships/domain/entities/client_plan_access.dart';
import '../../features/memberships/data/datasources/api_membership_data_source.dart';
import '../../features/memberships/data/repositories/membership_repository_impl.dart';
import '../../features/memberships/domain/repositories/coach_plans_source.dart';
import '../../features/memberships/domain/repositories/membership_repository.dart';
import '../../features/memberships/domain/usecases/load_coach_plans.dart';
import '../../features/memberships/domain/usecases/load_membership_offers.dart';
import '../../features/notifications/data/datasources/api_notifications_gateway.dart';
import '../../features/notifications/data/datasources/local_notification_gateway.dart';
import '../../features/notifications/data/repositories/notification_presenter_impl.dart';
import '../../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../../features/onboarding/data/datasources/api_goal_profile_data_source.dart';
import '../../features/notifications/domain/repositories/notification_presenter.dart';
import '../../features/notifications/domain/repositories/notifications_repository.dart';
import '../../features/onboarding/domain/repositories/goal_profile_repository.dart';
import '../../features/onboarding/domain/usecases/goal_usecases.dart';
import '../../features/plan/data/datasources/api_week_plan_data_source.dart';
import '../../features/plan/data/repositories/week_plan_repository_impl.dart';
import '../../features/plan/domain/repositories/week_plan_repository.dart';
import '../../features/plan/domain/usecases/load_week_plan.dart';
import '../../features/profile/data/datasources/api_avatar_gateway.dart';
import '../../features/profile/data/repositories/avatar_repository_impl.dart';
import '../../features/profile/domain/repositories/avatar_repository.dart';
import '../../features/progress/data/datasources/api_progress_data_source.dart';
import '../../features/progress/data/repositories/progress_repository_impl.dart';
import '../../features/progress/domain/repositories/progress_repository.dart';
import '../../features/progress/domain/usecases/load_progress.dart';
import '../../features/targets/data/datasources/api_targets_data_source.dart';
import '../../features/targets/data/repositories/targets_repository_impl.dart';
import '../../features/targets/domain/repositories/targets_repository.dart';
import '../../features/targets/domain/usecases/target_usecases.dart';
import '../../features/workouts/data/datasources/api_exercise_data_source.dart';
import '../../features/workouts/domain/repositories/exercise_repository.dart';
import '../../features/workouts/domain/repositories/session_repository.dart';
import '../../features/workouts/domain/repositories/workout_repository.dart';
import '../../features/workouts/domain/usecases/search_exercises.dart';
import '../session/session_gate.dart';

/// A hand-rolled locator: one place that builds the data layer.
/// Screens take what they need through their constructor, so tests pass fakes
/// and the goldens never touch the network.
abstract final class ServiceLocator {
  static TokenStore? _tokenStore;
  static CatalogueRepository? _catalogueRepository;
  static ProgramCatalogueRepository? _programCatalogueRepository;
  static MealRepository? _mealRepository;
  static ApiNutritionRepository? _nutritionRepository;
  static ExerciseRepository? _exerciseRepository;
  static WorkoutRepository? _workoutRepository;
  static SessionRepository? _sessionRepository;
  static CoachDirectoryRepository? _coachDirectoryRepository;
  static AuthRepository? _authRepository;

  /// Held for one registration journey: the details a person typed before the
  /// questionnaire. Nothing here is on the server until the last step.
  static final RegistrationDraft registrationDraft =
      RegistrationDraft(store: const RegistrationDraftStore());

  static GoalProfileRepository? _goalProfileRepository;
  static HomeRepository? _homeRepository;
  static WeekPlanRepository? _weekPlanRepository;
  static AttributionRepository? _attributionRepository;
  static MembershipRepository? _membershipRepository;
  static CoachPlansSource? _coachPlansSource;
  static ApiClientPlanSource? _clientPlanSource;
  static ApiPaymentDestinationsSource? _paymentDestinationsSource;
  static ProgressRepository? _progressRepository;
  static ChatRepository? _chatRepository;
  static FormCheckRepository? _formCheckRepository;
  static TargetsRepository? _targetsRepository;
  static NotificationsRepository? _notificationsRepository;
  static NotificationPresenter? _notificationPresenter;
  static AvatarRepository? _avatarRepository;

  /// Call once from main(), before the first frame.
  /// The read cache every [CachedApiClient] in the app shares, so one place
  /// can drop it when the account changes or the session ends.
  static final ApiCache cache = ApiCache(store: ApiCacheStore());

  static PushRegistrar? _push;

  /// Starts push registration: Firebase, the token, and the server row that
  /// says which phone belongs to who. Called once, after [init].
  static Future<void> startPush() async {
    final repository = _notificationsRepository;
    if (repository == null) return;
    final registrar = PushRegistrar(
      saveToken: repository.saveDeviceToken,
      forgetToken: repository.forgetDeviceToken,
    );
    _push = registrar;
    await registrar.start();
  }

  static void init() {
    // The API is the only backend: its address has a default, so a plain
    // `flutter run` on a fresh clone is wired, and a build without it runs on
    // the local fixtures instead of half a backend.
    if (!ApiConfig.isConfigured) return;
    // Signing out (or a session ending) drops every cached row with the id.
    SessionHolder.onSignedOut = () {
      cache.clear();
      unawaited(_push?.signedOut() ?? Future<void>.value());
    };
    // Pick up what the last run read, so a cold start without network still has
    // the plan and the programme on screen instead of an error.
    unawaited(cache.restore());
    final tokenStore = SecureTokenStore();
    _tokenStore = tokenStore;
    final apiClient = ApiClient(
      tokenStore: tokenStore,
      // The one place that knows a refresh failed is the client; the one place
      // that can send the person back to sign in is the app. This is the wire
      // between them, and nothing else in the app has to know about it.
      onSessionExpired: _sessionEnded,
    );
    _apiClient = apiClient;
    _catalogueRepository = CatalogueRepositoryImpl(
        ApiCatalogueDataSource(CachedApiClient(apiClient, cache: cache)));
    // The ready-made programs: the club's catalogue, on the same client and the
    // same cache as everything else the client screens read.
    _programCatalogueRepository = ProgramCatalogueRepositoryImpl(
        ApiProgramCatalogueDataSource(
            CachedApiClient(apiClient, cache: cache)));
    _mealRepository = MealRepositoryImpl(ApiMealDataSource(apiClient));
    // The nutrition plan is the coach's, read through the API on the same
    // account: there is no local copy of it to fall back to.
    _nutritionRepository =
        ApiConfig.isConfigured ? ApiNutritionRepository(apiClient) : null;
    _waterRepository =
        ApiConfig.isConfigured ? ApiWaterRepository(apiClient) : null;
    _waterReminder = WaterReminder();
    // The exercise catalogue is reference data on the API, cached like the
    // browse screen caches it: the library, the picker and a plan row all read
    // the same rows, so they cannot disagree.
    _exerciseRepository =
        ApiExerciseDataSource(CachedApiClient(apiClient, cache: cache));
    // The goal profile and the attribution are API reads too. The source
    // implements the repository itself: it maps the API's goal names to the
    // app's and throws the same AppException the screens already handle.
    _goalProfileRepository = ApiGoalProfileDataSource(apiClient);
    _attributionRepository = ApiAttributionDataSource(apiClient);
    _coachDirectoryRepository =
        CoachDirectoryRepositoryImpl(ApiCoachDataSource(apiClient));
    _authRepository =
        AuthRepositoryImpl(AuthApiDataSource(apiClient, tokenStore));
    _homeRepository = HomeRepositoryImpl(
        ApiHomeDataSource(CachedApiClient(apiClient, cache: cache)));
    _weekPlanRepository = WeekPlanRepositoryImpl(
        ApiWeekPlanDataSource(CachedApiClient(apiClient, cache: cache)));
    _membershipRepository =
        MembershipRepositoryImpl(ApiMembershipDataSource(apiClient));
    // One coach's tiers, asked for by the coach the client opened. The API is the
    // only place a price list exists, so this has no Supabase twin.
    _coachPlansSource =
        ApiConfig.isConfigured ? ApiCoachPlansSource(apiClient) : null;
    // The client's own plan, and where the money for it is sent. Both are the
    // admin's data, read from the API so a price or a number never ships in the app.
    _clientPlanSource =
        ApiConfig.isConfigured ? ApiClientPlanSource(apiClient) : null;
    _paymentDestinationsSource =
        ApiConfig.isConfigured ? ApiPaymentDestinationsSource(apiClient) : null;
    _progressRepository =
        ProgressRepositoryImpl(ApiProgressDataSource(apiClient));
    _chatRepository = ChatRepositoryImpl(ApiChatSource(apiClient));
    _formCheckRepository =
        FormCheckRepositoryImpl(ApiFormCheckGateway(apiClient));
    _targetsRepository = TargetsRepositoryImpl(ApiTargetsDataSource(apiClient));
    _notificationsRepository =
        NotificationsRepositoryImpl(ApiNotificationsGateway(apiClient));
    _avatarRepository = AvatarRepositoryImpl(ApiAvatarGateway(apiClient));
  }

  static NotificationsRepository? get notificationsRepository =>
      _notificationsRepository;

  /// The phone's notification surface. Built on first use and independent of
  /// the backend: the ask and the shade work in a demo build too, so a screen
  /// never has to branch on whether Supabase is configured.
  /// Storing a profile photo. Null in a build with no backend, where the photo
  /// block says so instead of offering an upload that cannot land.
  static AvatarRepository? get avatarRepository => _avatarRepository;

  static NotificationPresenter get notificationPresenter =>
      _notificationPresenter ??=
          NotificationPresenterImpl(LocalNotificationGateway());

  static CatalogueRepository? get catalogueRepository => _catalogueRepository;
  static MealRepository? get mealRepository => _mealRepository;
  static ApiNutritionRepository? get nutritionRepository =>
      _nutritionRepository;

  static ApiWaterRepository? _waterRepository;

  /// Today's water. Null without a configured API, which is the demo build.
  static ApiWaterRepository? get waterRepository => _waterRepository;

  /// The phone's water reminders. They need no API, only the phone.
  static WaterReminder? get waterReminder => _waterReminder;
  static WaterReminder? _waterReminder;
  static ExerciseRepository? get exerciseRepository => _exerciseRepository;

  static ProgramCatalogueRepository? get programCatalogueRepository =>
      _programCatalogueRepository;

  static BrowsePrograms? get browsePrograms {
    final repo = _programCatalogueRepository;
    return repo == null ? null : BrowsePrograms(repo);
  }

  static BrowseCatalogue? get browseCatalogue {
    final repo = _catalogueRepository;
    return repo == null ? null : BrowseCatalogue(repo);
  }

  /// The filter values the catalogue offers, for the sheets that used to open
  /// with nothing in them.
  static LoadCatalogueFilters? get catalogueFilters {
    final repo = _catalogueRepository;
    return repo == null ? null : LoadCatalogueFilters(repo);
  }

  /// How many exercises a filter would return, for the sheet's red button.
  static Future<int> Function(
      {String? bodyPart, String? equipment, String? target})?
      get catalogueCount {
    final repo = _catalogueRepository;
    if (repo == null) return null;
    return ({String? bodyPart, String? equipment, String? target}) => repo
        .count(bodyPart: bodyPart, equipment: equipment, target: target);
  }

  static LoadMealDay? get loadMealDay {
    final repo = _mealRepository;
    return repo == null ? null : LoadMealDay(repo);
  }

  static SaveMealCheckIn? get saveMealCheckIn {
    final repo = _mealRepository;
    return repo == null ? null : SaveMealCheckIn(repo);
  }

  /// The food catalogue search. Null with no backend: the add screen then says
  /// the catalogue is not reachable instead of showing an empty list.
  static ApiFoodSearch? get foodSearch {
    final client = _apiClient;
    return client == null ? null : ApiFoodSearch(client);
  }

  /// The saved exercises. Null with no backend: the heart is then absent rather
  /// than a button that cannot save anything.
  static ApiFavouritesSource? get favourites {
    final client = _apiClient;
    return client == null ? null : ApiFavouritesSource(client);
  }

  static LogMealEntry? get logMealEntry {
    final repo = _mealRepository;
    return repo == null ? null : LogMealEntry(repo);
  }

  static WorkoutRepository? get workoutRepository => _workoutRepository;
  static SessionRepository? get sessionRepository => _sessionRepository;

  static LoadCoaches? get loadCoaches {
    final repo = _coachDirectoryRepository;
    return repo == null ? null : LoadCoaches(repo);
  }

  static LoadCoach? get loadCoach {
    final repo = _coachDirectoryRepository;
    return repo == null ? null : LoadCoach(repo);
  }

  /// Everything the app needs to decide where it opens. Built here so a test can
  /// hand the same class different answers without a database.
  static SessionGate get sessionGate => SessionGate(
        loadCurrentUser: loadCurrentUser,
        loadGoalProfile: loadGoalProfile,
      );

  static LoadCurrentUser? get loadCurrentUser {
    final repo = _authRepository;
    return repo == null ? null : LoadCurrentUser(repo);
  }

  static SignIn? get signIn {
    final repo = _authRepository;
    return repo == null ? null : SignIn(repo);
  }

  static SignUp? get signUp {
    final repo = _authRepository;
    return repo == null ? null : SignUp(repo);
  }

  static UpdateProfile? get updateProfile {
    final repo = _authRepository;
    return repo == null ? null : UpdateProfile(repo);
  }

  /// Wipes what lives on this device and nothing else: the session, the
  /// choices kept locally, and the cached reads. No request goes to the server,
  /// so a workout, a meal or a membership cannot be lost this way.
  /// The one API client the app talks through, for the few screens that build
  /// their own read.
  static ApiClient? get apiClient => _apiClient;

  static Future<void> clearDeviceData() async {
    // The session goes first: it is what the cached reads were keyed by, so
    // dropping the id and the cache together means nothing from this account
    // can be read back on this device afterwards.
    SessionHolder.instance.signedOut();
    cache.clear();
    await _tokenStore?.clear();
    // The draft belongs to the account that was being created.
    registrationDraft.clear();
    // Only the account's own preferences. prefs.clear() also wiped the language
    // he chose, the rest length he set and the fact that the notification
    // permission was already asked: signing out sent an Arabic user back to
    // English and asked for notifications again, every time.
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(PendingSetQueue.key);
  }

  static SignOut? get signOut {
    final repo = _authRepository;
    return repo == null ? null : SignOut(repo);
  }

  /// Null in a build with no backend: the profile then has no delete row rather
  /// than a row that cannot do what it says.
  static DeleteAccount? get deleteAccount {
    final repo = _authRepository;
    return repo == null ? null : DeleteAccount(repo);
  }

  static VerifyEmail? get verifyEmail {
    final repo = _authRepository;
    return repo == null ? null : VerifyEmail(repo);
  }

  static ResendVerification? get resendVerification {
    final repo = _authRepository;
    return repo == null ? null : ResendVerification(repo);
  }

  static ForgotPassword? get forgotPassword {
    final repo = _authRepository;
    return repo == null ? null : ForgotPassword(repo);
  }

  /// The address a finished reset hands to the sign-in form. One shot: read
  /// once and it is gone, so a later visit starts empty.
  static String? _signInEmail;

  static void prefillSignIn(String email) => _signInEmail = email;

  static String? takeSignInEmail() {
    final email = _signInEmail;
    _signInEmail = null;
    return email;
  }

  static VerifyResetCode? get verifyResetCode {
    final repo = _authRepository;
    return repo == null ? null : VerifyResetCode(repo);
  }

  static ResetPassword? get resetPassword {
    final repo = _authRepository;
    return repo == null ? null : ResetPassword(repo);
  }

  static LoadGoalProfile? get loadGoalProfile {
    final repo = _goalProfileRepository;
    return repo == null ? null : LoadGoalProfile(repo);
  }

  static SaveGoalAnswers? get saveGoalAnswers {
    final repo = _goalProfileRepository;
    return repo == null ? null : SaveGoalAnswers(repo);
  }

  /// One assigned workout with its exercises, for the detail page.
  static ApiWorkoutDetailSource? get workoutDetailSource {
    final client = _apiClient;
    return client == null ? null : ApiWorkoutDetailSource(client);
  }

  /// The programme the coach sent, for the programme screen.
  static ApiProgrammeSource? get programmeSource {
    final client = _apiClient;
    return client == null ? null : ApiProgrammeSource(client);
  }

  /// The writes that make a workout of his own: create, rename, change, delete.
  static ApiOwnWorkoutSource? get ownWorkoutSource {
    final client = _apiClient;
    return client == null ? null : ApiOwnWorkoutSource(client);
  }

  /// The writes a client makes during a session: start, log a set, finish.
  static ApiSessionSource? get sessionSource {
    final client = _apiClient;
    return client == null
        ? null
        : ApiSessionSource(client, pendingSets: PendingSetQueue());
  }

  static ApiClient? _apiClient;

  /// Fires once per expired session, after the tokens are gone.
  static final StreamController<void> _sessionEndedController =
      StreamController<void>.broadcast();

  /// The app listens to this to put the sign-in screen back in front of the
  /// person whose session ended.
  static Stream<void> get sessionEnded => _sessionEndedController.stream;

  /// The session is over: no user, no tokens, and the app hears about it once.
  /// Called by the API client when a refresh can no longer save the session.
  static void _sessionEnded() {
    SessionHolder.instance.signedOut();
    if (!_sessionEndedController.isClosed) _sessionEndedController.add(null);
  }

  static LoadHomeOverview? get loadHomeOverview {
    final repo = _homeRepository;
    return repo == null ? null : LoadHomeOverview(repo);
  }

  static LoadWeekPlan? get loadWeekPlan {
    final repo = _weekPlanRepository;
    return repo == null ? null : LoadWeekPlan(repo);
  }

  static LoadCurrentTarget? get loadCurrentTarget {
    final repo = _targetsRepository;
    return repo == null ? null : LoadCurrentTarget(repo);
  }

  static SuggestTargets? get suggestTargets {
    final repo = _targetsRepository;
    return repo == null ? null : SuggestTargets(repo);
  }

  static AcceptTargets? get acceptTargets {
    final repo = _targetsRepository;
    return repo == null ? null : AcceptTargets(repo);
  }

  static UploadFormCheckClip? get uploadFormCheckClip {
    final repo = _formCheckRepository;
    return repo == null ? null : UploadFormCheckClip(repo);
  }

  /// The on-device form check, with the phone's own decoder and the bundled
  /// pose model. Null in a build with no API: the screen then says the check is
  /// not available instead of showing a report that could not be stored.
  static FormCheckAnalysisCubit Function()? get formCheckAnalysis {
    if (_formCheckRepository == null) return null;
    return () => FormCheckAnalysisCubit(
          pipeline: AnalysisPipeline(
            frames: DeviceVideoFrameSource(),
            detector: MediaPipePoseDetector(),
          ),
        );
  }

  /// Whether a coach is linked, so the form-check screen can offer the
  /// on-device check instead of a send that would be refused.
  static LoadCoachPresence? get loadCoachPresence {
    final repo = _formCheckRepository;
    return repo == null ? null : LoadCoachPresence(repo);
  }

  static SaveFormCheckClip? get saveFormCheckClip {
    final repo = _formCheckRepository;
    return repo == null ? null : SaveFormCheckClip(repo);
  }

  static LoadClientClips? get loadClientClips {
    final repo = _formCheckRepository;
    return repo == null ? null : LoadClientClips(repo);
  }

  static SignClipUrl? get signClipUrl {
    final repo = _formCheckRepository;
    return repo == null ? null : SignClipUrl(repo);
  }

  static MarkClipWatched? get markClipWatched {
    final repo = _formCheckRepository;
    return repo == null ? null : MarkClipWatched(repo);
  }

  static SendFormCheckClip? get sendFormCheckClip {
    final repo = _formCheckRepository;
    return repo == null ? null : SendFormCheckClip(repo);
  }

  static LoadProgress? get loadProgress {
    final repo = _progressRepository;
    return repo == null ? null : LoadProgress(repo);
  }

  static LoadConversation? get loadConversation {
    final repo = _chatRepository;
    return repo == null ? null : LoadConversation(repo);
  }

  static LoadOlderMessages? get loadOlderMessages {
    final repo = _chatRepository;
    return repo == null ? null : LoadOlderMessages(repo);
  }

  static WatchConversation? get watchConversation {
    final repo = _chatRepository;
    return repo == null ? null : WatchConversation(repo);
  }

  static SendChatMessage? get sendChatMessage {
    final repo = _chatRepository;
    return repo == null ? null : SendChatMessage(repo);
  }

  static SendChatAttachment? get sendChatAttachment {
    final repo = _chatRepository;
    return repo == null ? null : SendChatAttachment(repo);
  }

  static DeleteChatMessage? get deleteChatMessage {
    final repo = _chatRepository;
    return repo == null ? null : DeleteChatMessage(repo);
  }

  static WatchPeerTyping? get watchPeerTyping {
    final repo = _chatRepository;
    return repo == null ? null : WatchPeerTyping(repo);
  }

  static SetChatTyping? get setChatTyping {
    final repo = _chatRepository;
    return repo == null ? null : SetChatTyping(repo);
  }

  static LoadMembershipOffers? get loadMembershipOffers {
    final repo = _membershipRepository;
    return repo == null ? null : LoadMembershipOffers(repo);
  }

  /// What one coach sells. Null in a build with no API: the profile then says so
  /// instead of showing a price nobody set.
  static LoadCoachPlans? get loadCoachPlans {
    final source = _coachPlansSource;
    return source == null ? null : LoadCoachPlans(source);
  }

  /// Where the money is sent. Null in a build with no API: the payment screen
  /// then shows the receipt step alone instead of an empty list.
  static Future<List<PaymentDestination>> Function()?
      get loadPaymentDestinations {
    final source = _paymentDestinationsSource;
    return source == null ? null : source.read;
  }

  /// The client's own plan: his trial, and the plans the platform sells.
  static ApiClientPlanSource? get clientPlanSource => _clientPlanSource;

  static SubmitMembershipRequest? get submitMembershipRequest {
    final repo = _membershipRepository;
    return repo == null ? null : SubmitMembershipRequest(repo);
  }

  static UploadMembershipReceipt? get uploadMembershipReceipt {
    final repo = _membershipRepository;
    return repo == null ? null : UploadMembershipReceipt(repo);
  }

  static LoadAttributions? get loadAttributions {
    final repo = _attributionRepository;
    return repo == null ? null : LoadAttributions(repo);
  }

  static SearchExercises? get searchExercises {
    final repo = _exerciseRepository;
    return repo == null ? null : SearchExercises(repo);
  }
}
