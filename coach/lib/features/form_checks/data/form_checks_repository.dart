import '../domain/form_check.dart';

/// The clips sent to this coach: the list, the "I opened it" mark, and the
/// answer.
abstract class FormChecksRepository {
  /// Newest first. Pending ones are the ones that need him, so the screen shows
  /// them before the answered ones.
  Future<List<FormCheck>> load();

  /// Records that the clip was opened, so the client can see it was watched.
  Future<void> markWatched(String id);

  /// Answers the clip. The answer is what the client reads back, in the chat.
  Future<void> reply({required String id, required String body});
}
