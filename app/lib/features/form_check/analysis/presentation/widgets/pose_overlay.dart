import 'package:flutter/material.dart';

import '../../../../../core/ui/theme/app_colors.dart';
import '../../domain/pose.dart';

/// The skeleton drawn over the video, at the frame that is on screen.
///
/// The canvas is the video's own box, not the screen's: the parent puts this in
/// an [AspectRatio] of the clip, so a landmark's normalised x and y are the
/// canvas's width and height and no letterboxing maths is needed. That is also
/// why rotation and aspect ratio stay right without a transform: the decoder
/// hands back upright frames, and the box is already the clip's shape.
class PoseOverlay extends StatelessWidget {
  const PoseOverlay({
    super.key,
    required this.frame,
    this.showLeft = true,
    this.showRight = true,
  });

  final PoseFrame? frame;
  final bool showLeft;
  final bool showRight;

  @override
  Widget build(BuildContext context) {
    final pose = frame;
    if (pose == null || !pose.hasPose) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        painter: PoseSkeletonPainter(
          frame: pose,
          showLeft: showLeft,
          showRight: showRight,
        ),
      ),
    );
  }
}

class PoseSkeletonPainter extends CustomPainter {
  PoseSkeletonPainter({
    required this.frame,
    this.showLeft = true,
    this.showRight = true,
  });

  final PoseFrame frame;
  final bool showLeft;
  final bool showRight;

  /// The model's own connections, drawn as a body and not as a scatter of
  /// points: a coach reads a line between a hip and a knee faster than two dots.
  static const List<List<int>> _torso = <List<int>>[
    <int>[PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.rightShoulder],
    <int>[PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.leftHip],
    <int>[PoseLandmarkIndex.rightShoulder, PoseLandmarkIndex.rightHip],
    <int>[PoseLandmarkIndex.leftHip, PoseLandmarkIndex.rightHip],
    <int>[PoseLandmarkIndex.nose, PoseLandmarkIndex.leftShoulder],
    <int>[PoseLandmarkIndex.nose, PoseLandmarkIndex.rightShoulder],
  ];

  static const List<List<int>> _leftChain = <List<int>>[
    <int>[PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.leftElbow],
    <int>[PoseLandmarkIndex.leftElbow, PoseLandmarkIndex.leftWrist],
    <int>[PoseLandmarkIndex.leftHip, PoseLandmarkIndex.leftKnee],
    <int>[PoseLandmarkIndex.leftKnee, PoseLandmarkIndex.leftAnkle],
    <int>[PoseLandmarkIndex.leftAnkle, PoseLandmarkIndex.leftHeel],
    <int>[PoseLandmarkIndex.leftAnkle, PoseLandmarkIndex.leftFootIndex],
    <int>[PoseLandmarkIndex.leftHeel, PoseLandmarkIndex.leftFootIndex],
  ];

  static const List<List<int>> _rightChain = <List<int>>[
    <int>[PoseLandmarkIndex.rightShoulder, PoseLandmarkIndex.rightElbow],
    <int>[PoseLandmarkIndex.rightElbow, PoseLandmarkIndex.rightWrist],
    <int>[PoseLandmarkIndex.rightHip, PoseLandmarkIndex.rightKnee],
    <int>[PoseLandmarkIndex.rightKnee, PoseLandmarkIndex.rightAnkle],
    <int>[PoseLandmarkIndex.rightAnkle, PoseLandmarkIndex.rightHeel],
    <int>[PoseLandmarkIndex.rightAnkle, PoseLandmarkIndex.rightFootIndex],
    <int>[PoseLandmarkIndex.rightHeel, PoseLandmarkIndex.rightFootIndex],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final spine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4
      ..color = const Color(0xCCFFFFFF);
    final left = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4
      ..color = AppColors.red;
    final right = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4
      ..color = const Color(0xFF7FD1FF);

    Offset? point(int index) {
      final landmark = frame.at(index);
      if (landmark == null) return null;
      if (landmark.visibility < 0.5) return null;
      return Offset(landmark.x * size.width, landmark.y * size.height);
    }

    for (final connection in _torso) {
      _line(canvas, point(connection[0]), point(connection[1]), spine);
    }
    if (showLeft) {
      for (final connection in _leftChain) {
        _line(canvas, point(connection[0]), point(connection[1]), left);
      }
    }
    if (showRight) {
      for (final connection in _rightChain) {
        _line(canvas, point(connection[0]), point(connection[1]), right);
      }
    }

    final dot = Paint()..style = PaintingStyle.fill;
    for (final index in PoseLandmarkIndex.all) {
      final position = point(index);
      if (position == null) continue;
      final isLeft = _isLeft(index);
      if (isLeft && !showLeft) continue;
      if (!isLeft && !showRight) continue;
      dot.color = isLeft ? AppColors.red : const Color(0xFF7FD1FF);
      canvas.drawCircle(position, 3, dot);
    }
  }

  void _line(Canvas canvas, Offset? a, Offset? b, Paint paint) {
    if (a == null || b == null) return;
    canvas.drawLine(a, b, paint);
  }

  bool _isLeft(int index) {
    const right = <int>{
      PoseLandmarkIndex.rightShoulder,
      PoseLandmarkIndex.rightElbow,
      PoseLandmarkIndex.rightWrist,
      PoseLandmarkIndex.rightHip,
      PoseLandmarkIndex.rightKnee,
      PoseLandmarkIndex.rightAnkle,
      PoseLandmarkIndex.rightHeel,
      PoseLandmarkIndex.rightFootIndex,
    };
    return !right.contains(index);
  }

  @override
  bool shouldRepaint(PoseSkeletonPainter oldDelegate) =>
      oldDelegate.frame.timestampMs != frame.timestampMs ||
      oldDelegate.showLeft != showLeft ||
      oldDelegate.showRight != showRight;
}
