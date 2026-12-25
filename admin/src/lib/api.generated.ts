/**
 * Generated from openapi.json. Do not edit: run `npm run gen:types`.
 *
 * The API is the authority on what exists. This file is how the console finds
 * out before a person does.
 */

/** Every path the API serves, exactly as the API writes it. */
export type ApiPath =
  | '/api/v1/account'
  | '/api/v1/admin/announcements'
  | '/api/v1/admin/applications'
  | '/api/v1/admin/audit'
  | '/api/v1/admin/clients/{id}'
  | '/api/v1/admin/coach-applications'
  | '/api/v1/admin/coach-applications/{id}/approve'
  | '/api/v1/admin/coach-applications/{id}/reject'
  | '/api/v1/admin/coach-earnings'
  | '/api/v1/admin/coaches'
  | '/api/v1/admin/coaches/{id}'
  | '/api/v1/admin/content/pages'
  | '/api/v1/admin/content/pages/{slug}'
  | '/api/v1/admin/errors'
  | '/api/v1/admin/memberships'
  | '/api/v1/admin/overview'
  | '/api/v1/admin/payments'
  | '/api/v1/admin/plans'
  | '/api/v1/admin/plans/{id}'
  | '/api/v1/admin/platform-plans'
  | '/api/v1/admin/platform-plans/{id}'
  | '/api/v1/admin/receipts'
  | '/api/v1/admin/revenue'
  | '/api/v1/admin/settings'
  | '/api/v1/admin/settings/client-plan'
  | '/api/v1/admin/settings/client-trial'
  | '/api/v1/admin/settings/commission'
  | '/api/v1/admin/settings/payment-destinations'
  | '/api/v1/admin/stats'
  | '/api/v1/admin/subscriptions'
  | '/api/v1/admin/subscriptions/{id}/approve'
  | '/api/v1/admin/subscriptions/{id}/reject'
  | '/api/v1/admin/users'
  | '/api/v1/admin/users/{id}'
  | '/api/v1/auth/change-password'
  | '/api/v1/auth/forgot-password'
  | '/api/v1/auth/google'
  | '/api/v1/auth/login'
  | '/api/v1/auth/logout'
  | '/api/v1/auth/me'
  | '/api/v1/auth/refresh'
  | '/api/v1/auth/register'
  | '/api/v1/auth/resend-verification'
  | '/api/v1/auth/reset-password'
  | '/api/v1/auth/verify-email'
  | '/api/v1/auth/verify-email/confirm'
  | '/api/v1/auth/verify-reset-code'
  | '/api/v1/catalogue/exercises'
  | '/api/v1/catalogue/exercises/{id}'
  | '/api/v1/catalogue/foods'
  | '/api/v1/catalogue/meals'
  | '/api/v1/catalogue/meals/{id}'
  | '/api/v1/catalogue/meta'
  | '/api/v1/catalogue/terms'
  | '/api/v1/client/chat'
  | '/api/v1/client/chat/{messageId}'
  | '/api/v1/client/coach'
  | '/api/v1/client/coaches'
  | '/api/v1/client/coaches/{id}'
  | '/api/v1/client/coaches/{id}/plans'
  | '/api/v1/client/favourites'
  | '/api/v1/client/favourites/{exerciseId}'
  | '/api/v1/client/form-checks'
  | '/api/v1/client/goal-profile'
  | '/api/v1/client/home'
  | '/api/v1/client/meals'
  | '/api/v1/client/meals/{id}'
  | '/api/v1/client/nutrition-plan'
  | '/api/v1/client/nutrition-plan/items/{itemId}'
  | '/api/v1/client/nutrition-plan/meals/{mealId}'
  | '/api/v1/client/nutrition-plan/meals/{mealId}/eaten'
  | '/api/v1/client/plan'
  | '/api/v1/client/plan/subscribe'
  | '/api/v1/client/program'
  | '/api/v1/client/progress'
  | '/api/v1/client/sessions'
  | '/api/v1/client/sessions/{id}/cancel'
  | '/api/v1/client/subscriptions'
  | '/api/v1/client/subscriptions/{id}/cancel'
  | '/api/v1/client/targets'
  | '/api/v1/client/targets/accept'
  | '/api/v1/client/water'
  | '/api/v1/client/workouts'
  | '/api/v1/client/workouts/{id}'
  | '/api/v1/client/workouts/{id}/complete'
  | '/api/v1/client/workouts/{id}/exercises'
  | '/api/v1/client/workouts/{id}/exercises/{exerciseId}'
  | '/api/v1/client/workouts/{id}/exercises/{exerciseId}/status'
  | '/api/v1/client/workouts/{id}/logs'
  | '/api/v1/client/workouts/{id}/start'
  | '/api/v1/coach/application'
  | '/api/v1/coach/application/draft'
  | '/api/v1/coach/assignments'
  | '/api/v1/coach/chat/{clientId}'
  | '/api/v1/coach/chat/{clientId}/read'
  | '/api/v1/coach/chat/{clientId}/stream'
  | '/api/v1/coach/chat/{clientId}/{messageId}'
  | '/api/v1/coach/clients'
  | '/api/v1/coach/clients/{clientId}/meals/{mealId}'
  | '/api/v1/coach/clients/{id}'
  | '/api/v1/coach/clients/{id}/progress'
  | '/api/v1/coach/clients/{id}/targets'
  | '/api/v1/coach/conversations'
  | '/api/v1/coach/earnings'
  | '/api/v1/coach/form-checks'
  | '/api/v1/coach/form-checks/{id}/analysis'
  | '/api/v1/coach/form-checks/{id}/analysis/review'
  | '/api/v1/coach/form-checks/{id}/reply'
  | '/api/v1/coach/form-checks/{id}/watched'
  | '/api/v1/coach/home'
  | '/api/v1/coach/me'
  | '/api/v1/coach/meals'
  | '/api/v1/coach/meals/{id}'
  | '/api/v1/coach/nutrition-plans'
  | '/api/v1/coach/nutrition-plans/{id}'
  | '/api/v1/coach/nutrition-plans/{id}/send'
  | '/api/v1/coach/payments'
  | '/api/v1/coach/plans'
  | '/api/v1/coach/plans/{id}'
  | '/api/v1/coach/programs'
  | '/api/v1/coach/programs/{id}'
  | '/api/v1/coach/programs/{id}/assign'
  | '/api/v1/coach/programs/{id}/days'
  | '/api/v1/coach/sessions'
  | '/api/v1/coach/sessions/{id}'
  | '/api/v1/coach/subscriptions'
  | '/api/v1/coach/workouts'
  | '/api/v1/coach/workouts/{id}'
  | '/api/v1/coach/workouts/{id}/exercises'
  | '/api/v1/coach/workouts/{id}/exercises/{exerciseId}'
  | '/api/v1/content/pages'
  | '/api/v1/content/pages/{slug}'
  | '/api/v1/notifications'
  | '/api/v1/notifications/devices'
  | '/api/v1/notifications/devices/{token}'
  | '/api/v1/notifications/read-all'
  | '/api/v1/notifications/unread-count'
  | '/api/v1/notifications/{id}/read'
  | '/api/v1/payment-destinations'
  | '/api/v1/uploads'
  | '/api/v1/uploads/{id}'
  ;

/** A path with its id filled in, which is how a detail screen asks. */
export type ApiPathFilled =
  | ApiPath
  | `/api/v1/admin/clients/${string}`
  | `/api/v1/admin/coach-applications/${string}/approve`
  | `/api/v1/admin/coach-applications/${string}/reject`
  | `/api/v1/admin/coaches/${string}`
  | `/api/v1/admin/content/pages/${string}`
  | `/api/v1/admin/plans/${string}`
  | `/api/v1/admin/platform-plans/${string}`
  | `/api/v1/admin/subscriptions/${string}/approve`
  | `/api/v1/admin/subscriptions/${string}/reject`
  | `/api/v1/admin/users/${string}`
  | `/api/v1/catalogue/exercises/${string}`
  | `/api/v1/catalogue/meals/${string}`
  | `/api/v1/client/chat/${string}`
  | `/api/v1/client/coaches/${string}`
  | `/api/v1/client/coaches/${string}/plans`
  | `/api/v1/client/favourites/${string}`
  | `/api/v1/client/meals/${string}`
  | `/api/v1/client/nutrition-plan/items/${string}`
  | `/api/v1/client/nutrition-plan/meals/${string}`
  | `/api/v1/client/nutrition-plan/meals/${string}/eaten`
  | `/api/v1/client/sessions/${string}/cancel`
  | `/api/v1/client/subscriptions/${string}/cancel`
  | `/api/v1/client/workouts/${string}`
  | `/api/v1/client/workouts/${string}/complete`
  | `/api/v1/client/workouts/${string}/exercises`
  | `/api/v1/client/workouts/${string}/exercises/${string}`
  | `/api/v1/client/workouts/${string}/exercises/${string}/status`
  | `/api/v1/client/workouts/${string}/logs`
  | `/api/v1/client/workouts/${string}/start`
  | `/api/v1/coach/chat/${string}`
  | `/api/v1/coach/chat/${string}/read`
  | `/api/v1/coach/chat/${string}/stream`
  | `/api/v1/coach/chat/${string}/${string}`
  | `/api/v1/coach/clients/${string}/meals/${string}`
  | `/api/v1/coach/clients/${string}`
  | `/api/v1/coach/clients/${string}/progress`
  | `/api/v1/coach/clients/${string}/targets`
  | `/api/v1/coach/form-checks/${string}/analysis`
  | `/api/v1/coach/form-checks/${string}/analysis/review`
  | `/api/v1/coach/form-checks/${string}/reply`
  | `/api/v1/coach/form-checks/${string}/watched`
  | `/api/v1/coach/meals/${string}`
  | `/api/v1/coach/nutrition-plans/${string}`
  | `/api/v1/coach/nutrition-plans/${string}/send`
  | `/api/v1/coach/plans/${string}`
  | `/api/v1/coach/programs/${string}`
  | `/api/v1/coach/programs/${string}/assign`
  | `/api/v1/coach/programs/${string}/days`
  | `/api/v1/coach/sessions/${string}`
  | `/api/v1/coach/workouts/${string}`
  | `/api/v1/coach/workouts/${string}/exercises`
  | `/api/v1/coach/workouts/${string}/exercises/${string}`
  | `/api/v1/content/pages/${string}`
  | `/api/v1/notifications/devices/${string}`
  | `/api/v1/notifications/${string}/read`
  | `/api/v1/uploads/${string}`
  ;

/** A path with a query string on it, which the typed call still accepts. */
export type ApiPathWithQuery = ApiPathFilled | `${ApiPathFilled}?${string}`;

/** Which methods each path answers, and whether it needs a session. */
export const API_OPERATIONS: Record<ApiPath, readonly string[]> = {
  '/api/v1/account': ['DELETE'],
  '/api/v1/admin/announcements': ['GET', 'POST'],
  '/api/v1/admin/applications': ['GET'],
  '/api/v1/admin/audit': ['GET'],
  '/api/v1/admin/clients/{id}': ['GET'],
  '/api/v1/admin/coach-applications': ['GET'],
  '/api/v1/admin/coach-applications/{id}/approve': ['POST'],
  '/api/v1/admin/coach-applications/{id}/reject': ['POST'],
  '/api/v1/admin/coach-earnings': ['GET'],
  '/api/v1/admin/coaches': ['GET'],
  '/api/v1/admin/coaches/{id}': ['GET', 'PATCH'],
  '/api/v1/admin/content/pages': ['GET'],
  '/api/v1/admin/content/pages/{slug}': ['PUT'],
  '/api/v1/admin/errors': ['GET'],
  '/api/v1/admin/memberships': ['GET'],
  '/api/v1/admin/overview': ['GET'],
  '/api/v1/admin/payments': ['GET', 'POST'],
  '/api/v1/admin/plans': ['GET'],
  '/api/v1/admin/plans/{id}': ['PATCH'],
  '/api/v1/admin/platform-plans': ['GET', 'POST'],
  '/api/v1/admin/platform-plans/{id}': ['PATCH'],
  '/api/v1/admin/receipts': ['GET'],
  '/api/v1/admin/revenue': ['GET'],
  '/api/v1/admin/settings': ['GET'],
  '/api/v1/admin/settings/client-plan': ['PUT'],
  '/api/v1/admin/settings/client-trial': ['PUT'],
  '/api/v1/admin/settings/commission': ['PUT'],
  '/api/v1/admin/settings/payment-destinations': ['PUT'],
  '/api/v1/admin/stats': ['GET'],
  '/api/v1/admin/subscriptions': ['GET'],
  '/api/v1/admin/subscriptions/{id}/approve': ['POST'],
  '/api/v1/admin/subscriptions/{id}/reject': ['POST'],
  '/api/v1/admin/users': ['GET'],
  '/api/v1/admin/users/{id}': ['GET', 'PATCH'],
  '/api/v1/auth/change-password': ['POST'],
  '/api/v1/auth/forgot-password': ['POST'],
  '/api/v1/auth/google': ['POST'],
  '/api/v1/auth/login': ['POST'],
  '/api/v1/auth/logout': ['POST'],
  '/api/v1/auth/me': ['GET', 'PATCH'],
  '/api/v1/auth/refresh': ['POST'],
  '/api/v1/auth/register': ['POST'],
  '/api/v1/auth/resend-verification': ['POST'],
  '/api/v1/auth/reset-password': ['POST'],
  '/api/v1/auth/verify-email': ['POST'],
  '/api/v1/auth/verify-email/confirm': ['GET'],
  '/api/v1/auth/verify-reset-code': ['POST'],
  '/api/v1/catalogue/exercises': ['GET'],
  '/api/v1/catalogue/exercises/{id}': ['GET'],
  '/api/v1/catalogue/foods': ['GET'],
  '/api/v1/catalogue/meals': ['GET'],
  '/api/v1/catalogue/meals/{id}': ['GET'],
  '/api/v1/catalogue/meta': ['GET'],
  '/api/v1/catalogue/terms': ['GET'],
  '/api/v1/client/chat': ['GET', 'POST'],
  '/api/v1/client/chat/{messageId}': ['DELETE'],
  '/api/v1/client/coach': ['GET'],
  '/api/v1/client/coaches': ['GET'],
  '/api/v1/client/coaches/{id}': ['GET'],
  '/api/v1/client/coaches/{id}/plans': ['GET'],
  '/api/v1/client/favourites': ['GET'],
  '/api/v1/client/favourites/{exerciseId}': ['DELETE', 'POST'],
  '/api/v1/client/form-checks': ['GET', 'POST'],
  '/api/v1/client/goal-profile': ['GET', 'POST'],
  '/api/v1/client/home': ['GET'],
  '/api/v1/client/meals': ['GET', 'POST'],
  '/api/v1/client/meals/{id}': ['DELETE', 'PATCH'],
  '/api/v1/client/nutrition-plan': ['GET'],
  '/api/v1/client/nutrition-plan/items/{itemId}': ['PUT'],
  '/api/v1/client/nutrition-plan/meals/{mealId}': ['PUT'],
  '/api/v1/client/nutrition-plan/meals/{mealId}/eaten': ['DELETE', 'POST'],
  '/api/v1/client/plan': ['GET'],
  '/api/v1/client/plan/subscribe': ['POST'],
  '/api/v1/client/program': ['GET'],
  '/api/v1/client/progress': ['GET'],
  '/api/v1/client/sessions': ['GET'],
  '/api/v1/client/sessions/{id}/cancel': ['POST'],
  '/api/v1/client/subscriptions': ['GET', 'POST'],
  '/api/v1/client/subscriptions/{id}/cancel': ['POST'],
  '/api/v1/client/targets': ['GET', 'POST'],
  '/api/v1/client/targets/accept': ['POST'],
  '/api/v1/client/water': ['GET', 'PUT'],
  '/api/v1/client/workouts': ['GET', 'POST'],
  '/api/v1/client/workouts/{id}': ['DELETE', 'GET', 'PATCH'],
  '/api/v1/client/workouts/{id}/complete': ['POST'],
  '/api/v1/client/workouts/{id}/exercises': ['POST'],
  '/api/v1/client/workouts/{id}/exercises/{exerciseId}': ['DELETE', 'PATCH'],
  '/api/v1/client/workouts/{id}/exercises/{exerciseId}/status': ['POST'],
  '/api/v1/client/workouts/{id}/logs': ['POST'],
  '/api/v1/client/workouts/{id}/start': ['POST'],
  '/api/v1/coach/application': ['GET', 'POST'],
  '/api/v1/coach/application/draft': ['PUT'],
  '/api/v1/coach/assignments': ['GET', 'POST'],
  '/api/v1/coach/chat/{clientId}': ['GET', 'POST'],
  '/api/v1/coach/chat/{clientId}/read': ['POST'],
  '/api/v1/coach/chat/{clientId}/stream': ['GET'],
  '/api/v1/coach/chat/{clientId}/{messageId}': ['DELETE'],
  '/api/v1/coach/clients': ['GET'],
  '/api/v1/coach/clients/{clientId}/meals/{mealId}': ['PATCH'],
  '/api/v1/coach/clients/{id}': ['GET'],
  '/api/v1/coach/clients/{id}/progress': ['GET'],
  '/api/v1/coach/clients/{id}/targets': ['PUT'],
  '/api/v1/coach/conversations': ['GET'],
  '/api/v1/coach/earnings': ['GET'],
  '/api/v1/coach/form-checks': ['GET'],
  '/api/v1/coach/form-checks/{id}/analysis': ['GET', 'PUT'],
  '/api/v1/coach/form-checks/{id}/analysis/review': ['PUT'],
  '/api/v1/coach/form-checks/{id}/reply': ['POST'],
  '/api/v1/coach/form-checks/{id}/watched': ['PATCH'],
  '/api/v1/coach/home': ['GET'],
  '/api/v1/coach/me': ['GET', 'PATCH'],
  '/api/v1/coach/meals': ['GET', 'POST'],
  '/api/v1/coach/meals/{id}': ['DELETE', 'PATCH'],
  '/api/v1/coach/nutrition-plans': ['GET', 'POST'],
  '/api/v1/coach/nutrition-plans/{id}': ['GET', 'PUT'],
  '/api/v1/coach/nutrition-plans/{id}/send': ['POST'],
  '/api/v1/coach/payments': ['GET'],
  '/api/v1/coach/plans': ['GET', 'POST'],
  '/api/v1/coach/plans/{id}': ['DELETE', 'PATCH'],
  '/api/v1/coach/programs': ['GET', 'POST'],
  '/api/v1/coach/programs/{id}': ['DELETE', 'PATCH'],
  '/api/v1/coach/programs/{id}/assign': ['POST'],
  '/api/v1/coach/programs/{id}/days': ['POST', 'PUT'],
  '/api/v1/coach/sessions': ['GET', 'POST'],
  '/api/v1/coach/sessions/{id}': ['PATCH'],
  '/api/v1/coach/subscriptions': ['GET'],
  '/api/v1/coach/workouts': ['GET', 'POST'],
  '/api/v1/coach/workouts/{id}': ['DELETE', 'GET', 'PATCH'],
  '/api/v1/coach/workouts/{id}/exercises': ['POST'],
  '/api/v1/coach/workouts/{id}/exercises/{exerciseId}': ['DELETE'],
  '/api/v1/content/pages': ['GET'],
  '/api/v1/content/pages/{slug}': ['GET'],
  '/api/v1/notifications': ['GET'],
  '/api/v1/notifications/devices': ['POST'],
  '/api/v1/notifications/devices/{token}': ['DELETE'],
  '/api/v1/notifications/read-all': ['POST'],
  '/api/v1/notifications/unread-count': ['GET'],
  '/api/v1/notifications/{id}/read': ['POST'],
  '/api/v1/payment-destinations': ['GET'],
  '/api/v1/uploads': ['POST'],
  '/api/v1/uploads/{id}': ['DELETE', 'GET'],
};

/** The contract this file was generated from, for a reader who wants the whole of it. */
export const API_TITLE = "FIT CLUB API";
export const API_VERSION = "1.0.0";
export const API_PATH_COUNT = 141;
