import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fit_club_coach/features/coach_ai_analysis/data/analysis_pipeline.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/pose_detector.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/video_downloader.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/video_frame_source.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/analysis_report.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/analysis_report_json.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/analysis_repository.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/coach_review.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/exercise_spec.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/pose.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/presentation/analysis_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// A side-on body at a given knee angle, in a 9:16 frame.
PoseFrame poseAt(int timestampMs, double kneeAngle) {
  const aspect = 720 / 1280;
  const hip = (0.50, 0.30);
  const knee = (0.50, 0.55);
  final radians = kneeAngle * math.pi / 180;
  final ankle = (
    knee.$1 + 0.25 * math.sin(radians) / aspect,
    knee.$2 - 0.25 * math.cos(radians),
  );
  final landmarks = List<PoseLandmark>.filled(
    PoseLandmarkIndex.count,
    const PoseLandmark(x: 0.5, y: 0.5, z: 0, visibility: 0.95, presence: 0.95),
  );
  void set(int index, double x, double y) =>
      landmarks[index] = PoseLandmark(x: x, y: y, z: 0, visibility: 0.95, presence: 0.95);
  set(PoseLandmarkIndex.leftShoulder, 0.49, 0.28);
  set(PoseLandmarkIndex.rightShoulder, 0.51, 0.28);
  set(PoseLandmarkIndex.leftHip, hip.$1 - 0.01, hip.$2);
  set(PoseLandmarkIndex.rightHip, hip.$1 + 0.01, hip.$2);
  set(PoseLandmarkIndex.leftKnee, knee.$1, knee.$2);
  set(PoseLandmarkIndex.rightKnee, knee.$1, knee.$2);
  set(PoseLandmarkIndex.leftAnkle, ankle.$1, ankle.$2);
  set(PoseLandmarkIndex.rightAnkle, ankle.$1, ankle.$2);
  set(PoseLandmarkIndex.leftHeel, ankle.$1 - 0.02, ankle.$2 + 0.02);
  set(PoseLandmarkIndex.rightHeel, ankle.$1 - 0.02, ankle.$2 + 0.02);
  set(PoseLandmarkIndex.leftFootIndex, ankle.$1 + 0.06, ankle.$2 + 0.02);
  set(PoseLandmarkIndex.rightFootIndex, ankle.$1 + 0.06, ankle.$2 + 0.02);
  return PoseFrame(
    timestampMs: timestampMs,
    imageWidth: 720,
    imageHeight: 1280,
    landmarks: landmarks,
  );
}

class _FakeDownloader implements VideoDownloader {
  _FakeDownloader({this.fail = false});

  final bool fail;
  final List<String> discarded = <String>[];
  int calls = 0;

  @override
  Future<String> fetch(
    String url, {
    required String intoFileName,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    calls++;
    if (fail) throw StateError('no network');
    onProgress?.call(0.5);
    return '/tmp/$intoFileName';
  }

  @override
  Future<void> discard(String path) async => discarded.add(path);
}

class _FakeFrames implements VideoFrameSource {
  _FakeFrames({required this.timestamps, this.failOpen = false});

  final List<int> timestamps;
  final bool failOpen;
  bool closed = false;

  @override
  Future<VideoClipInfo> open(String path, {int maxDimension = 640}) async {
    if (failOpen) throw StateError('bad codec');
    return VideoClipInfo(
      path: path,
      duration: Duration(milliseconds: timestamps.isEmpty ? 0 : timestamps.last),
      width: 720,
      height: 1280,
      frameRate: 4,
      rotationDegrees: 0,
    );
  }

  @override
  Stream<RgbaFrame> sample({required double sampleFps, bool Function()? isCancelled}) async* {
    for (final timestamp in timestamps) {
      if (isCancelled?.call() ?? false) return;
      yield RgbaFrame(
        rgba: Uint8List.fromList(<int>[0, 0, 0, 255]),
        width: 1,
        height: 1,
        timestampMs: timestamp,
      );
    }
  }

  @override
  Future<void> close() async => closed = true;
}

class _FakeDetector implements PoseDetector {
  _FakeDetector({this.angles});

  /// Knee angle for each frame, by index.
  final List<double>? angles;
  final List<int> seenTimestamps = <int>[];
  bool opened = false;
  bool closed = false;

  @override
  Future<void> open() async => opened = true;

  @override
  Future<PoseFrame> detect(RgbaFrame frame) async {
    seenTimestamps.add(frame.timestampMs);
    final index = seenTimestamps.length - 1;
    final angle = angles == null ? 90.0 : angles![index % angles!.length];
    return poseAt(frame.timestampMs, angle);
  }

  @override
  Future<void> close() async => closed = true;
}

class _FakeRepository implements AnalysisRepository {
  AnalysisReport? savedReport;
  CoachReview? savedReview;
  AnalysisRecord record = AnalysisRecord.empty;

  @override
  Future<AnalysisRecord> load(String formCheckId) async => record;

  @override
  Future<void> saveReport(AnalysisReport report) async => savedReport = report;

  @override
  Future<void> saveReview(CoachReview review) async => savedReview = review;
}

/// A set that goes from 170 down to 95 and back, once every 2 seconds.
List<double> squatAngles({int reps = 2, double depth = 95}) {
  final angles = <double>[];
  for (var rep = 0; rep < reps; rep++) {
    for (var step = 0; step <= 8; step++) {
      final t = step / 8;
      final phase = t <= 0.5 ? t * 2 : (1 - t) * 2;
      angles.add(170 + (depth - 170) * phase);
    }
  }
  return angles;
}

List<int> timestampsFor(int count) => <int>[for (var i = 0; i < count; i++) i * 250];

void main() {
  final spec = ExerciseSpec.byKind(ExerciseKind.squat);

  test('the pipeline runs a clip end to end and deletes it afterwards', () async {
    final angles = squatAngles();
    final downloader = _FakeDownloader();
    final frames = _FakeFrames(timestamps: timestampsFor(angles.length));
    final detector = _FakeDetector(angles: angles);
    final pipeline = AnalysisPipeline(frames: frames, detector: detector, downloader: downloader);

    final stages = <AnalysisStage>[];
    final run = await pipeline.analyse(
      formCheckId: 'clip-1',
      videoUrl: 'https://example.test/clip.mp4',
      spec: spec,
      exerciseLabel: 'سكوات',
      onProgress: (progress) => stages.add(progress.stage),
      now: () => DateTime(2026, 12, 20),
    );

    expect(run.report.status, AnalysisStatus.completed);
    expect(run.report.repetitionCount, 2);
    expect(run.poses.length, angles.length);
    expect(detector.opened, isTrue);
    expect(detector.closed, isTrue);
    expect(frames.closed, isTrue);
    expect(downloader.discarded, <String>['/tmp/clip-clip-1']);
    expect(stages, contains(AnalysisStage.inferring));
    expect(stages.last, AnalysisStage.done);
  });

  test('every frame reaches the model with the decoder timestamp', () async {
    final angles = squatAngles(reps: 1);
    final timestamps = timestampsFor(angles.length);
    final detector = _FakeDetector(angles: angles);
    final pipeline = AnalysisPipeline(
      frames: _FakeFrames(timestamps: timestamps),
      detector: detector,
      downloader: _FakeDownloader(),
    );
    await pipeline.analyse(
      formCheckId: 'clip-2',
      videoUrl: 'https://example.test/clip.mp4',
      spec: spec,
      exerciseLabel: 'سكوات',
      onProgress: (_) {},
    );
    expect(detector.seenTimestamps, timestamps);
  });

  test('cancelling stops the run and still deletes the clip', () async {
    final downloader = _FakeDownloader();
    final pipeline = AnalysisPipeline(
      frames: _FakeFrames(timestamps: timestampsFor(40)),
      detector: _FakeDetector(angles: squatAngles(reps: 5)),
      downloader: downloader,
    );
    var frames = 0;
    await expectLater(
      pipeline.analyse(
        formCheckId: 'clip-3',
        videoUrl: 'https://example.test/clip.mp4',
        spec: spec,
        exerciseLabel: 'سكوات',
        onProgress: (progress) {
          if (progress.stage == AnalysisStage.inferring) frames = progress.framesDone;
        },
        isCancelled: () => frames >= 3,
      ),
      throwsA(isA<AnalysisCancelled>()),
    );
    expect(downloader.discarded, isNotEmpty);
  });

  test('a clip the device cannot open comes back as a failed report', () async {
    final downloader = _FakeDownloader();
    final pipeline = AnalysisPipeline(
      frames: _FakeFrames(timestamps: timestampsFor(4), failOpen: true),
      detector: _FakeDetector(),
      downloader: downloader,
    );
    final run = await pipeline.analyse(
      formCheckId: 'clip-4',
      videoUrl: 'https://example.test/clip.mp4',
      spec: spec,
      exerciseLabel: 'سكوات',
      onProgress: (_) {},
    );
    expect(run.report.status, AnalysisStatus.failed);
    expect(run.report.failureReason, 'analysis_failed');
    expect(downloader.discarded, isNotEmpty);
  });

  test('a failed download is a failed report, not a crash', () async {
    final downloader = _FakeDownloader(fail: true);
    final pipeline = AnalysisPipeline(
      frames: _FakeFrames(timestamps: timestampsFor(4)),
      detector: _FakeDetector(),
      downloader: downloader,
    );
    final run = await pipeline.analyse(
      formCheckId: 'clip-5',
      videoUrl: 'https://example.test/clip.mp4',
      spec: spec,
      exerciseLabel: 'سكوات',
      onProgress: (_) {},
    );
    expect(run.report.status, AnalysisStatus.failed);
    expect(run.report.failureReason, 'analysis_failed');
  });

  group('controller', () {
    AnalysisCubit build(_FakeRepository repository) => AnalysisCubit(
          formCheckId: 'clip-6',
          videoUrl: 'https://example.test/clip.mp4',
          pipeline: AnalysisPipeline(
            frames: _FakeFrames(timestamps: timestampsFor(squatAngles(depth: 130).length)),
            detector: _FakeDetector(angles: squatAngles(depth: 130)),
            downloader: _FakeDownloader(),
          ),
          repository: repository,
          exercise: spec,
        );

    test('an analysis is stored and only the accepted findings are sent', () async {
      final repository = _FakeRepository();
      final controller = build(repository);
      await controller.analyse(now: () => DateTime(2026, 12, 20));

      expect(controller.report, isNotNull);
      expect(repository.savedReport, isNotNull);
      expect(controller.hasPoses, isTrue);

      final issues = controller.report!.orderedIssues;
      expect(issues, isNotEmpty);
      controller.decide(issues.first.code, FindingDecision.accepted);

      var delivered = '';
      final ok = await controller.send(
        'x',
        deliver: (body) async {
          delivered = body;
          return true;
        },
      );
      expect(ok, isTrue);
      expect(controller.sent, isTrue);
      expect(repository.savedReview, isNotNull);
      expect(delivered, 'x');
    });

    test('a send the server rejects leaves the review unapproved', () async {
      final controller = build(_FakeRepository());
      final ok = await controller.send('x', deliver: (_) async => false);
      expect(ok, isFalse);
      expect(controller.sent, isFalse);
      expect(controller.review.hasApproved, isFalse);
    });

    test('a stored analysis is read back with its review', () async {
      final repository = _FakeRepository()
        ..record = AnalysisRecord(
          report: analysisReportFromJson('clip-6', {
            'exercise_id': 'squat',
            'exercise_label': 'سكوات',
            'status': 'completed',
            'sampled_frames': 10,
            'pose_frames': 9,
            'confidence': 0.8,
            'repetitions': <dynamic>[],
            'issues': <dynamic>[],
          }),
          review: const CoachReview(formCheckId: 'clip-6', notes: 'شغل حلو'),
        );
      final controller = build(repository);
      await controller.load();
      expect(controller.report, isNotNull);
      expect(controller.review.notes, 'شغل حلو');
      expect(controller.loaded, isTrue);
    });
  });
}
