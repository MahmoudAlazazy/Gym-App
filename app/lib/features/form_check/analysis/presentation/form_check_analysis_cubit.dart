import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/analysis_pipeline.dart';
import '../domain/analysis_report.dart';
import '../domain/pattern.dart';
import '../domain/pattern_catalogue.dart';
import '../domain/pose.dart';

/// Where the analysis on the client's phone is.
enum FormCheckAnalysisStatus { idle, running, done, failed }

/// One run of the on-device analysis, as one immutable value.
class FormCheckAnalysisState {
  const FormCheckAnalysisState({
    this.status = FormCheckAnalysisStatus.idle,
    this.progress = AnalysisProgress.idle,
    this.report,
    this.poses = const <PoseFrame>[],
    this.failureReason,
  });

  final FormCheckAnalysisStatus status;
  final AnalysisProgress progress;
  final AnalysisReport? report;

  /// The landmarks the report was built from, kept in memory to draw the
  /// skeleton over the clip. Never stored: they are a copy of the client's clip.
  final List<PoseFrame> poses;

  final String? failureReason;

  bool get isRunning => status == FormCheckAnalysisStatus.running;
  bool get hasReport => report != null && report!.status.isDone && report!.hasPose;

  FormCheckAnalysisState copyWith({
    FormCheckAnalysisStatus? status,
    AnalysisProgress? progress,
    AnalysisReport? report,
    List<PoseFrame>? poses,
    String? failureReason,
    bool clearReport = false,
    bool clearFailure = false,
  }) =>
      FormCheckAnalysisState(
        status: status ?? this.status,
        progress: progress ?? this.progress,
        report: clearReport ? null : (report ?? this.report),
        poses: clearReport ? const <PoseFrame>[] : (poses ?? this.poses),
        failureReason: clearFailure ? null : (failureReason ?? this.failureReason),
      );
}

/// Runs the form check on the client's phone, for a client with no coach.
///
/// The pipeline is injected, so the states this screen shows can be produced in
/// a test without a camera, a decoder or a model: the screen's job is to say
/// what is happening, and what is happening is what this class emits.
class FormCheckAnalysisCubit extends Cubit<FormCheckAnalysisState> {
  FormCheckAnalysisCubit({this.pipeline})
      : super(const FormCheckAnalysisState());

  /// Null means this build has no analysis: the screen says so instead of
  /// pretending a report exists.
  final AnalysisPipeline? pipeline;

  bool get isAvailable => pipeline != null;

  bool _cancelled = false;

  /// Reads the clip and produces the report for [exerciseName].
  Future<void> run({
    required Uint8List bytes,
    required String extension,
    required String exerciseName,
    String? exerciseId,
  }) async {
    if (pipeline == null) {
      emit(state.copyWith(
        status: FormCheckAnalysisStatus.failed,
        failureReason: 'model_unavailable',
      ));
      return;
    }
    _cancelled = false;
    final spec = PatternSpec.of(PatternCatalogue.patternForName(exerciseName));
    emit(FormCheckAnalysisState(
      status: FormCheckAnalysisStatus.running,
      progress: const AnalysisProgress(stage: AnalysisStage.opening, fraction: 0.02),
    ));
    try {
      final run = await pipeline!.analyse(
        formCheckId: exerciseId ?? 'local',
        clipBytes: bytes,
        extension: extension,
        spec: spec,
        exerciseLabel: exerciseName,
        onProgress: (progress) {
          if (!isClosed) emit(state.copyWith(progress: progress));
        },
        isCancelled: () => _cancelled,
      );
      if (isClosed) return;
      final usable = run.report.status.isDone && run.report.hasPose;
      emit(FormCheckAnalysisState(
        status: usable ? FormCheckAnalysisStatus.done : FormCheckAnalysisStatus.failed,
        progress: const AnalysisProgress(stage: AnalysisStage.done, fraction: 1),
        report: run.report,
        poses: run.poses,
        failureReason: run.report.failureReason,
      ));
    } on AnalysisCancelled {
      if (isClosed) return;
      emit(FormCheckAnalysisState(
        status: FormCheckAnalysisStatus.idle,
        progress: const AnalysisProgress(stage: AnalysisStage.cancelled),
      ));
    }
  }

  void cancel() => _cancelled = true;

  void reset() => emit(const FormCheckAnalysisState());
}
