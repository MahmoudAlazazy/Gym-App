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
import 'package:fit_club_coach/features/coach_ai_analysis/presentation/screens/analysis_workspace_screen.dart';
import 'package:fit_club_coach/features/form_checks/domain/form_check.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/frozen_clock.dart';

/// The analysis workspace, section by section.
///
/// This screen is the one the plan could not split safely, because every part of
/// it reads the screen's own fields. Before anything moves, it is pinned here:
/// what it draws with nothing yet, with a stored report, with a decision taken,
/// after a send, and when the server would not keep the report.

class _NoFrames implements VideoFrameSource {
  @override
  Future<VideoClipInfo> open(String path, {int maxDimension = 640}) async => throw UnimplementedError();

  @override
  Stream<RgbaFrame> sample({required double sampleFps, bool Function()? isCancelled}) async* {}

  @override
  Future<void> close() async {}
}

class _NoDetector implements PoseDetector {
  @override
  Future<void> open() async {}

  @override
  Future<PoseFrame> detect(RgbaFrame frame) async => throw UnimplementedError();

  @override
  Future<void> close() async {}
}

class _NoDownloader implements VideoDownloader {
  @override
  Future<String> fetch(
    String url, {
    required String intoFileName,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> discard(String path) async {}
}

class _Repo implements AnalysisRepository {
  _Repo({this.record = AnalysisRecord.empty, this.failSave = false});

  AnalysisRecord record;
  final bool failSave;
  CoachReview? savedReview;
  AnalysisReport? savedReport;

  @override
  Future<AnalysisRecord> load(String formCheckId) async => record;

  @override
  Future<void> saveReport(AnalysisReport report) async {
    if (failSave) throw StateError('the server refused it');
    savedReport = report;
  }

  @override
  Future<void> saveReview(CoachReview review) async => savedReview = review;
}

const _formCheck = FormCheck(
  id: 'clip-1',
  clientId: 'c1',
  clientName: 'أحمد سيد',
  exercise: 'سكوات',
  videoUrl: 'https://example.test/clip.mp4',
  status: 'answered',
);

AnalysisReport _report({List<Map<String, Object?>> issues = const []}) =>
    analysisReportFromJson('clip-1', {
      'exercise_id': 'squat',
      'exercise_label': 'سكوات',
      'status': 'completed',
      'sampled_frames': 20,
      'pose_frames': 18,
      'confidence': 0.82,
      'repetitions': [
        {'index': 1, 'start_ms': 0, 'end_ms': 1400, 'depth_angle': 92.0},
      ],
      'issues': issues,
    });

AnalysisCubit _cubit(_Repo repo) => AnalysisCubit(
      formCheckId: 'clip-1',
      videoUrl: 'https://example.test/clip.mp4',
      pipeline: AnalysisPipeline(
        frames: _NoFrames(),
        detector: _NoDetector(),
        downloader: _NoDownloader(),
      ),
      repository: repo,
      exercise: ExerciseSpec.match('سكوات'),
    );

Widget _app(AnalysisCubit cubit) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: AnalysisWorkspaceScreen(
        formCheck: _formCheck,
        controller: cubit,
        onSend: (_) async => true,
      ),
    );

/// A pipeline that answers at once with the report the screen should draw.
class _Pipeline extends AnalysisPipeline {
  _Pipeline()
      : super(
          frames: _NoFrames(),
          detector: _NoDetector(),
          downloader: _NoDownloader(),
        );

  @override
  Future<AnalysisRun> analyse({
    required String formCheckId,
    required String videoUrl,
    required ExerciseSpec spec,
    required String exerciseLabel,
    required void Function(AnalysisProgress) onProgress,
    bool Function()? isCancelled,
    DateTime Function() now = DateTime.now,
  }) async {
    onProgress(const AnalysisProgress(stage: AnalysisStage.reporting, fraction: 0.9));
    return AnalysisRun(report: _report());
  }
}

void main() {
  freezeClock();

  Future<void> pump(WidgetTester tester, AnalysisCubit cubit) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();
  }

  testWidgets('with nothing analysed yet it offers the run and no review', (tester) async {
    final cubit = _cubit(_Repo());
    await pump(tester, cubit);

    expect(find.text('حلّل الفيديو'), findsOneWidget, reason: 'the run control is there');
    expect(find.text('مراجعتك'), findsNothing, reason: 'a review of nothing is not a section');
    await cubit.close();
  });

  testWidgets('a stored report draws its numbers, its findings and the review', (tester) async {
    final repo = _Repo(
      record: AnalysisRecord(
        report: _report(issues: [
          {
            'code': 'knee_travel',
            'severity': 'moderate',
            'label': 'الركبة بتدخل لجوه',
            'detail': 'الركبة بتميل لجوه في آخر التكرار.',
          },
        ]),
        review: const CoachReview(formCheckId: 'clip-1'),
      ),
    );
    final cubit = _cubit(repo);
    await cubit.load();
    await pump(tester, cubit);

    expect(find.text('الثقة'), findsOneWidget);
    expect(find.text('تكرارات'), findsOneWidget);
    expect(find.text('اللي لقاه التحليل'), findsOneWidget);
    expect(find.text('مراجعتك'), findsOneWidget, reason: 'the review sits under the report');
    await cubit.close();
  });

  testWidgets('nothing accepted means nothing to send', (tester) async {
    final cubit = _cubit(_Repo(record: AnalysisRecord(
      report: _report(issues: [
        {
          'code': 'knee_travel',
          'severity': 'moderate',
          'label': 'الركبة بتدخل لجوه',
          'detail': 'الركبة بتميل لجوه في آخر التكرار.',
        },
      ]),
      review: const CoachReview(formCheckId: 'clip-1'),
    )));
    await cubit.load();
    await pump(tester, cubit);

    expect(cubit.hasAccepted, isFalse);
    cubit.decide('knee_travel', FindingDecision.accepted);
    await tester.pumpAndSettle();
    expect(cubit.hasAccepted, isTrue, reason: 'accepting a finding is what makes a message');
    await cubit.close();
  });

  testWidgets('a sent review says so, and the server kept it', (tester) async {
    final repo = _Repo(record: AnalysisRecord(
      report: _report(),
      review: const CoachReview(formCheckId: 'clip-1', notes: 'شغل حلو'),
    ));
    final cubit = _cubit(repo);
    await cubit.load();
    await pump(tester, cubit);

    final ok = await cubit.send('شغل حلو', deliver: (_) async => true);
    await tester.pumpAndSettle();

    expect(ok, isTrue);
    // The sentence carries directional isolates around its full stop, so it is
    // matched by its words rather than by the whole string.
    expect(find.textContaining('اتبعت'), findsOneWidget);
    expect(repo.savedReview, isNotNull, reason: 'the review is kept beside the report');
    await cubit.close();
  });

  testWidgets('a report the server would not keep says so, and the run still counts', (tester) async {
    final repo = _Repo(failSave: true);
    final cubit = AnalysisCubit(
      formCheckId: 'clip-1',
      videoUrl: 'https://example.test/clip.mp4',
      pipeline: _Pipeline(),
      repository: repo,
      exercise: ExerciseSpec.match('سكوات'),
    );
    await cubit.load();
    await pump(tester, cubit);

    await cubit.analyse(now: () => DateTime(2026, 12, 20));
    await tester.pumpAndSettle();

    expect(cubit.report, isNotNull, reason: 'the run produced a report');
    expect(cubit.notStored, isTrue, reason: 'the server refused to keep it');
    expect(find.textContaining('التحليل مش متحفظ على السيرفر'), findsOneWidget);
    await cubit.close();
  });
}
