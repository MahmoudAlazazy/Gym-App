/// A write the database refused must never look like a write that worked.
///
/// Row level security refuses an UPDATE or a DELETE by matching no rows, and
/// PostgREST answers that with success and an empty result. The screens already
/// know how to show a failure; what they never saw was the failure itself. Ask
/// for the written rows back and raise when there are none.
Future<void> requireWritten(
  Future<List<Map<String, dynamic>>> rows,
  String what,
) async {
  final written = await rows;
  if (written.isEmpty) {
    throw StateError('$what was not written: the database refused it');
  }
}
