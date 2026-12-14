import '../error/app_exception.dart';

/// A write that answers with no rows changed nothing.
///
/// PostgREST answers 204 for an update or a delete that matched no row, and a
/// row filtered out by row level security looks exactly the same from here: a
/// silent success on a write that never happened. So every write whose result a
/// person can see asks for the id back and checks that something came back.
void ensureWritten(List<Map<String, dynamic>> rows) {
  if (rows.isEmpty) {
    throw const AppException(
      'the write matched no row',
      code: 'nothing_written',
    );
  }
}
