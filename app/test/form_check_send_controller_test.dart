import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/services/document_picker.dart';
import 'package:gym_app/features/form_check/data/datasources/form_check_gateway.dart';
import 'package:gym_app/features/form_check/data/repositories/form_check_repository_impl.dart';
import 'package:gym_app/features/form_check/domain/entities/form_check_clip.dart';
import 'package:gym_app/features/form_check/domain/usecases/form_check_usecases.dart';
import 'package:gym_app/features/form_check/presentation/coach_clips_controller.dart';
import 'package:gym_app/features/form_check/presentation/form_check_send_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sending a clip: the happy path, an upload that fails, a row insert that fails
/// after the upload, and a project where file 19 was never run. The rule the
/// last two exist for: one clip must never become two rows or two files.

class _FakeGateway implements FormCheckGateway {
  _FakeGateway({
    this.uploadFails = 0,
    this.insertFails = 0,
    this.bucketMissing = false,
    this.signFails = false,
  });

  /// How many upload attempts fail before one succeeds.
  int uploadFails;
  int insertFails;
  final bool bucketMissing;
  final bool signFails;

  int uploadCalls = 0;
  int insertCalls = 0;
  final List<String> rows = [];
  final List<String> signedPaths = [];
  final List<String> watched = [];
  final Map<String, List<CoachClip>> byClient = {};

  @override
  String? get currentUserId => 'client-1';

  @override
  Future<String?> coachOf(String clientId) async => 'coach-1';

  @override
  Future<void> uploadBytes({
    required String path,
    required Uint8List bytes,
    required String extension,
  }) async {
    uploadCalls++;
    if (bucketMissing) {
      throw const StorageException('Bucket not found', statusCode: '404');
    }
    if (uploadFails > 0) {
      uploadFails--;
      throw const StorageException('network unreachable', statusCode: '500');
    }
  }

  @override
  Future<String> insertClip({
    required String clientId,
    required String coachId,
    required String storagePath,
    required String exerciseName,
    int? durationSeconds,
    String? note,
  }) async {
    insertCalls++;
    if (insertFails > 0) {
      insertFails--;
      throw const PostgrestException(
          message: 'permission denied', code: '42501');
    }
    rows.add(storagePath);
    return 'clip-${rows.length}';
  }

  @override
  Future<List<CoachClip>> clipsForClient(String clientId) async =>
      byClient[clientId] ?? const [];

  @override
  Future<String> createSignedUrl(String storagePath) async {
    signedPaths.add(storagePath);
    if (signFails) {
      throw const StorageException('Object not found', statusCode: '404');
    }
    return 'https://example.invalid/$storagePath';
  }

  @override
  Future<void> markWatched(String clipId) async => watched.add(clipId);
}

final _empty = Uint8List(0);
final _clip =
    PickedDocument(name: 'squat.mp4', extension: 'mp4', bytes: _empty);

FormCheckSendController _controller(_FakeGateway gateway) {
  final repository = FormCheckRepositoryImpl(gateway);
  return FormCheckSendController(
    upload: UploadFormCheckClip(repository),
    save: SaveFormCheckClip(repository),
  );
}

void main() {
  test('a clip is uploaded once and written once', () async {
    final gateway = _FakeGateway();
    final controller = _controller(gateway)
      ..chooseClip(_clip, durationSeconds: 14)
      ..setExerciseName('Back squat')
      ..setNote('Knees cave on the way up');

    expect(await controller.send(), isTrue);
    expect(gateway.uploadCalls, 1);
    expect(gateway.rows.length, 1);
    expect(controller.sent?.exerciseName, 'Back squat');
    expect(controller.sent?.durationSeconds, 14);
    expect(controller.sent?.note, 'Knees cave on the way up');
    expect(controller.failure, isNull);
  });

  test('a failed upload writes no row, and a retry uploads once more',
      () async {
    final gateway = _FakeGateway(uploadFails: 1);
    final controller = _controller(gateway)
      ..chooseClip(_clip)
      ..setExerciseName('Back squat');

    expect(await controller.send(), isFalse);
    expect(controller.failure, isA<AppException>());
    expect(gateway.rows, isEmpty);
    expect(controller.uploadedPath, isNull);

    expect(await controller.send(), isTrue);
    expect(gateway.uploadCalls, 2);
    expect(gateway.rows.length, 1);
  });

  test('a failed row insert keeps the file, so the retry uploads nothing',
      () async {
    final gateway = _FakeGateway(insertFails: 1);
    final controller = _controller(gateway)
      ..chooseClip(_clip)
      ..setExerciseName('Back squat');

    expect(await controller.send(), isFalse);
    expect(controller.uploadedPath, isNotNull);
    expect(gateway.rows, isEmpty);

    expect(await controller.send(), isTrue);
    // One upload for the whole affair: the retry reused the stored file.
    expect(gateway.uploadCalls, 1);
    expect(gateway.rows.length, 1);
    expect(gateway.rows.single, controller.uploadedPath);
  });

  test('a project without file 19 says so, and writes no row', () async {
    final gateway = _FakeGateway(bucketMissing: true);
    final controller = _controller(gateway)
      ..chooseClip(_clip)
      ..setExerciseName('Back squat');

    expect(await controller.send(), isFalse);
    expect((controller.failure as AppException).code,
        FormCheckRepositoryImpl.missingBucket);
    expect(gateway.rows, isEmpty);
  });

  test('choosing a different clip forgets the stored file', () async {
    final gateway = _FakeGateway(insertFails: 1);
    final controller = _controller(gateway)
      ..chooseClip(_clip)
      ..setExerciseName('Back squat');

    await controller.send();
    expect(controller.fileIsStored, isTrue);
    controller.chooseClip(
        PickedDocument(name: 'deadlift.mp4', extension: 'mp4', bytes: _empty));
    expect(controller.fileIsStored, isFalse);
  });

  test('with no backend the screen is told, and nothing is sent', () async {
    final controller = FormCheckSendController()..chooseClip(_clip);
    controller.setExerciseName('Back squat');
    expect(controller.isDemo, isTrue);
    expect(controller.canSend, isFalse);
    await expectLater(controller.send(), throwsA(isA<AppException>()));
  });

  group('the coach side', () {
    CoachClip clip(String id, String clientId) => CoachClip(
          id: id,
          clientId: clientId,
          exerciseName: 'Back squat',
          storagePath: '$clientId/$id.mp4',
          recordedAt: DateTime(2026, 12, 14),
        );

    CoachClipsController controller(_FakeGateway gateway) {
      final repository = FormCheckRepositoryImpl(gateway);
      return CoachClipsController(
        load: LoadClientClips(repository),
        signUrl: SignClipUrl(repository),
        markWatched: MarkClipWatched(repository),
      );
    }

    test('a coach only ever reads the client he asked for', () async {
      final gateway = _FakeGateway()
        ..byClient['client-1'] = [clip('a', 'client-1'), clip('b', 'client-1')]
        ..byClient['client-2'] = [clip('c', 'client-2')];
      final coach = controller(gateway);

      await coach.loadFor('client-1');
      expect(coach.clips.map((c) => c.id), ['a', 'b']);

      await coach.loadFor('client-2');
      expect(coach.clips.map((c) => c.id), ['c']);
    });

    test('opening a clip signs a private link and records the watch', () async {
      final gateway = _FakeGateway()
        ..byClient['client-1'] = [clip('a', 'client-1')];
      final coach = controller(gateway);
      await coach.loadFor('client-1');

      final url = await coach.open(coach.clips.single);
      expect(url, 'https://example.invalid/client-1/a.mp4');
      expect(gateway.watched, ['a']);
      expect(coach.clips.single.watched, isTrue);
    });

    test('a file that is gone marks the row instead of breaking the list',
        () async {
      final gateway = _FakeGateway(signFails: true)
        ..byClient['client-1'] = [clip('a', 'client-1')];
      final coach = controller(gateway);
      await coach.loadFor('client-1');

      await expectLater(
          coach.open(coach.clips.single), throwsA(isA<AppException>()));
      expect(coach.playbackFailurePath, 'client-1/a.mp4');
      expect(coach.clips.length, 1);
    });
  });
}
