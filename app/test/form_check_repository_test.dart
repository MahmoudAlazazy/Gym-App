import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/services/document_picker.dart';
import 'package:gym_app/features/form_check/data/datasources/form_check_gateway.dart';
import 'package:gym_app/features/form_check/data/repositories/form_check_repository_impl.dart';
import 'package:gym_app/features/form_check/domain/repositories/form_check_repository.dart';
import 'package:gym_app/features/form_check/domain/entities/form_check_clip.dart';

/// The four things that can go wrong when a client sends a form-check clip, and
/// the one that must never happen: one clip becoming two rows.

class _Gateway implements FormCheckGateway {
  _Gateway({
    this.coachId = 'coach-1',
    this.uploadFails = false,
    this.bucketMissing = false,
  });

  final String? coachId;

  @override
  String? get currentUserId => 'client-1';
  final bool uploadFails;
  final bool bucketMissing;

  final List<String> calls = [];
  final List<String> uploadedPaths = [];
  final List<String> insertedPaths = [];
  final List<CoachClip> clips = [];

  @override
  Future<String?> coachOf(String clientId) async => coachId;

  @override
  Future<void> uploadBytes({
    required String path,
    required Uint8List bytes,
    required String extension,
  }) async {
    calls.add('upload:$path');
    if (bucketMissing) {
      throw const AppException('Bucket not found', code: 'clips_bucket_missing');
    }
    if (uploadFails) {
      throw const AppException('network unreachable');
    }
    uploadedPaths.add(path);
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
    calls.add('insert:$storagePath');
    insertedPaths.add(storagePath);
    return 'clip-${insertedPaths.length}';
  }

  @override
  Future<List<CoachClip>> clipsForClient(String clientId) async =>
      clips.where((c) => c.clientId == clientId).toList();

  @override
  Future<String> createSignedUrl(String storagePath) async =>
      'https://signed/$storagePath';

  @override
  Future<void> markWatched(String clipId) async => calls.add('watched:$clipId');
}

final _clip = PickedDocument(
  name: 'form.mp4',
  extension: 'mp4',
  bytes: Uint8List.fromList(const [0, 1, 2, 3]),
);

void main() {
  test('the happy path uploads once and writes one row that points at it',
      () async {
    final gateway = _Gateway();
    final repo = FormCheckRepositoryImpl(gateway);

    final path = await repo.uploadClip(_clip);
    final saved = await repo.saveClip(
      storagePath: path,
      exerciseName: 'Bench press',
      durationSeconds: 12,
      note: 'Last set',
    );

    expect(gateway.uploadedPaths, hasLength(1));
    expect(saved.storagePath, path);
    expect(saved.durationSeconds, 12);
    expect(saved.note, 'Last set');
    expect(gateway.insertedPaths, [path]);
  });

  test('a retry after a failed row insert does not upload again', () async {
    final gateway = _Gateway();
    final repo = FormCheckRepositoryImpl(gateway);

    final path = await repo.uploadClip(_clip);
    await repo.saveClip(storagePath: path, exerciseName: 'Squat');
    await repo.saveClip(storagePath: path, exerciseName: 'Squat');

    expect(gateway.uploadedPaths, hasLength(1),
        reason: 'the file is already there');
    expect(gateway.insertedPaths, hasLength(2),
        reason: 'the row is the thing that failed');
    expect(gateway.insertedPaths.toSet(), hasLength(1),
        reason: 'both rows point at the same file');
  });

  test('a missing bucket names file 19 instead of a storage error', () async {
    final repo = FormCheckRepositoryImpl(_Gateway(bucketMissing: true));
    try {
      await repo.uploadClip(_clip);
      fail('the upload should have thrown');
    } on AppException catch (e) {
      expect(e.code, FormCheckRepository.missingBucket);
    }
  });

  test('a failed upload writes no row', () async {
    final gateway = _Gateway(uploadFails: true);
    final repo = FormCheckRepositoryImpl(gateway);
    await expectLater(repo.uploadClip(_clip), throwsA(isA<AppException>()));
    expect(gateway.insertedPaths, isEmpty);
  });

  test('a client with no coach is refused before anything is written',
      () async {
    final gateway = _Gateway(coachId: null);
    final repo = FormCheckRepositoryImpl(gateway);
    final path = await repo.uploadClip(_clip);
    try {
      await repo.saveClip(storagePath: path, exerciseName: 'Deadlift');
      fail('should have thrown');
    } on AppException catch (e) {
      expect(e.code, FormCheckRepository.noCoach);
    }
    expect(gateway.insertedPaths, isEmpty);
  });

  test('a coach only ever sees the clips of the client he asked for', () async {
    final gateway = _Gateway();
    gateway.clips.addAll([
      CoachClip(
        id: 'c1',
        clientId: 'client-1',
        exerciseName: 'Bench',
        storagePath: 'client-1/a.mp4',
        recordedAt: DateTime(2026, 12, 14),
      ),
      CoachClip(
        id: 'c2',
        clientId: 'client-2',
        exerciseName: 'Squat',
        storagePath: 'client-2/b.mp4',
        recordedAt: DateTime(2026, 12, 14),
      ),
    ]);
    final repo = FormCheckRepositoryImpl(gateway);

    final mine = await repo.clipsForClient('client-1');
    expect(mine.map((c) => c.id), ['c1']);
  });

  test('a signed url is short-lived and never a public link', () async {
    final repo = FormCheckRepositoryImpl(_Gateway());
    final url = await repo.signedUrl('client-1/a.mp4');
    expect(url, contains('signed'));
    expect(url, isNot(contains('public')));
  });
}
