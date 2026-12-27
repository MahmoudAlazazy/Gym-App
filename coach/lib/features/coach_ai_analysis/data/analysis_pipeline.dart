import '../domain/analysis_report.dart';
import '../domain/engines/analysis_engine.dart';
import '../domain/exercise_spec.dart';
import '../domain/pose.dart';
import 'pose_detector.dart';
import 'video_downloader.dart';
import 'video_frame_source.dart';
import '../../../core/observability/app_log.dart';

/// Where a run is.
enum AnalysisStage {
  idle,
  downloading,
  opening,
  inferring,
  reporting,
  done,
  failed,
  cancelled,
}

/// What to show the coach while he waits.
class AnalysisProgress {
  const AnalysisProgress({
    required this.stage,
    this.fraction = 0,
    this.framesDone = 0,
    this.framesTotal = 0,
  });

  final AnalysisStage stage;

  /// 0 to 1 across the whole run.
  final double fraction;

  final int framesDone;
  final int framesTotal;

  static const AnalysisProgress idle = AnalysisProgress(stage: AnalysisStage.idle);

  int get percent => (fraction.clamp(0.0, 1.0) * 100).round();
}

/// What one run produced: the report, and the poses it was built from.
///
/// The poses are kept only in memory for the session: they are what draws the
/// skeleton over the video while the coach reviews it. They are not stored with
/// the report, because a report is a handful of numbers about a body and a full
/// landmark sequence is a file-sized copy of the client's clip.
class AnalysisRun {
  const AnalysisRun({required this.report, this.poses = const <PoseFrame>[]});

  final AnalysisReport report;
  final List<PoseFrame> poses;
}

/// Thrown when the coach leaves or cancels a run.
class AnalysisCancelled implements Exception {
  const AnalysisCancelled();

  @override
  String toString() => 'AnalysisCancelled';
}

/// The whole on-device pipeline: fetch, decode, infer, analyse.
///
/// Everything it needs is injected, so the same code that runs on the coach's
/// phone runs in a test with a fake decoder and a fake model, and the parts that
/// cannot be tested here are exactly the parts that are faked.
///
/// Memory: one frame is held at a time, never the clip's frames. A one-minute
/// clip at 4 samples a second is 240 inferences and one decoded frame in hand at
/// any moment. Nothing is written to disk except the clip itself, which is
/// deleted when the run ends however it ends.
class AnalysisPipeline {
  AnalysisPipeline({
    required this.frames,
    required this.detector,
    required this.downloader,
    this.engine = const ExerciseAnalysisEngine(),
    this.sampleFps = 4,
    this.maxDimension = 640,
  });

  final VideoFrameSource frames;
  final PoseDetector detector;
  final VideoDownloader downloader;
  final ExerciseAnalysisEngine engine;

  /// How many frames a second are handed to the model. Four is enough for a
  /// rep that takes a second or more, and eight times cheaper than thirty.
  final double sampleFps;

  final int maxDimension;

  Future<AnalysisRun> analyse({
    required String formCheckId,
    required String videoUrl,
    required ExerciseSpec spec,
    required String exerciseLabel,
    required void Function(AnalysisProgress) onProgress,
    bool Function()? isCancelled,
    DateTime Function() now = DateTime.now,
  }) async {
    String? downloaded;
    try {
      onProgress(const AnalysisProgress(stage: AnalysisStage.downloading, fraction: 0.02));
      downloaded = await downloader.fetch(
        videoUrl,
        intoFileName: 'clip-$formCheckId',
        onProgress: (progress) {
          final value = progress < 0 ? 0.1 : 0.02 + progress * 0.23;
          onProgress(AnalysisProgress(stage: AnalysisStage.downloading, fraction: value));
        },
        isCancelled: isCancelled,
      );
      _throwIfCancelled(isCancelled);

      onProgress(const AnalysisProgress(stage: AnalysisStage.opening, fraction: 0.27));
      final info = await frames.open(downloaded, maxDimension: maxDimension);
      if (!info.isUsable) {
        return AnalysisRun(
          report: engine.analyse(
            sequence: _emptySequence(info.duration),
            spec: spec,
            formCheckId: formCheckId,
            exerciseLabel: exerciseLabel,
            now: now(),
            failureReason: 'clip_unreadable',
          ),
        );
      }

      await detector.open();
      final collected = <PoseFrame>[];
      final estimatedFrames = (info.duration.inMilliseconds / 1000 * sampleFps).ceil().clamp(1, 100000);

      await for (final frame in frames.sample(sampleFps: sampleFps, isCancelled: isCancelled)) {
        _throwIfCancelled(isCancelled);
        final pose = await detector.detect(frame);
        collected.add(pose);
        final fraction = 0.3 + 0.6 * (collected.length / estimatedFrames).clamp(0.0, 1.0);
        onProgress(AnalysisProgress(
          stage: AnalysisStage.inferring,
          fraction: fraction,
          framesDone: collected.length,
          framesTotal: estimatedFrames,
        ));
      }

      _throwIfCancelled(isCancelled);
      onProgress(AnalysisProgress(
        stage: AnalysisStage.reporting,
        fraction: 0.95,
        framesDone: collected.length,
        framesTotal: collected.length,
      ));

      final sequence = PoseSequence(
        frames: collected,
        clipDuration: info.duration,
        sampledFrames: collected.length,
        sourceWidth: info.width,
        sourceHeight: info.height,
        frameRate: info.frameRate,
      );
      final report = engine.analyse(
        sequence: sequence,
        spec: spec,
        formCheckId: formCheckId,
        exerciseLabel: exerciseLabel,
        now: now(),
      );
      onProgress(AnalysisProgress(
        stage: AnalysisStage.done,
        fraction: 1,
        framesDone: collected.length,
        framesTotal: collected.length,
      ));
      return AnalysisRun(report: report, poses: collected);
    } on AnalysisCancelled {
      onProgress(const AnalysisProgress(stage: AnalysisStage.cancelled));
      rethrow;
    } catch (error) {
      onProgress(const AnalysisProgress(stage: AnalysisStage.failed));
      return AnalysisRun(
        report: engine.analyse(
          sequence: _emptySequence(Duration.zero),
          spec: spec,
          formCheckId: formCheckId,
          exerciseLabel: exerciseLabel,
          now: now(),
          failureReason: _reason(error),
        ),
      );
    } finally {
      // The model and the decoder hold real device resources, and the clip is
      // private: all three are released however the run ended.
      try {
        await detector.close();
      } catch (error, stack) {
        AppLog.warn('analysis_pipeline', error, stack);
        // Nothing to add: the run is already over.
      }
      try {
        await frames.close();
      } catch (error, stack) {
        AppLog.warn('analysis_pipeline', error, stack);
        // Same rule: the decoder is being let go, and a refusal to close it is
        // not something the coach can act on.
      }
      if (downloaded != null) {
        try {
          await downloader.discard(downloaded);
        } catch (error, stack) {
          AppLog.warn('analysis_pipeline', error, stack);
          // The clip stays in the app's own cache directory when the discard
          // fails; the next run clears it. Nothing to tell the coach mid-run.
        }
      }
    }
  }

  PoseSequence _emptySequence(Duration duration) => PoseSequence(
        frames: const <PoseFrame>[],
        clipDuration: duration,
        sampledFrames: 0,
      );

  void _throwIfCancelled(bool Function()? isCancelled) {
    if (isCancelled?.call() ?? false) throw const AnalysisCancelled();
  }

  /// A short, stable reason for a failed run. Never the exception's text: it can
  /// hold a URL, and a URL here is the client's private clip.
  String _reason(Object error) {
    final text = error.runtimeType.toString();
    if (error is! Exception && error is! Error) return 'analysis_failed';
    return switch (text) {
      'HttpException' => 'download_failed',
      'RuntimeUnavailableException' => 'model_unavailable',
      'ModelDownloadException' => 'model_unavailable',
      'TaskException' => 'model_rejected_frame',
      'PlatformException' => 'decoder_failed',
      _ => 'analysis_failed',
    };
  }
}
