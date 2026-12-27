import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';

/// The four red corner brackets from his reference.
class FormCheckCorners extends StatelessWidget {
  const FormCheckCorners({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: FormCheckCornerPainter(), size: Size.infinite);
  }
}

class FormCheckCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.red
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const inset = 12.0;
    const arm = 26.0;
    final corners = <List<Offset>>[
      <Offset>[
        const Offset(inset, inset + arm),
        const Offset(inset, inset),
        const Offset(inset + arm, inset),
      ],
      <Offset>[
        Offset(size.width - inset - arm, inset),
        Offset(size.width - inset, inset),
        Offset(size.width - inset, inset + arm),
      ],
      <Offset>[
        Offset(inset, size.height - inset - arm),
        Offset(inset, size.height - inset),
        Offset(inset + arm, size.height - inset),
      ],
      <Offset>[
        Offset(size.width - inset - arm, size.height - inset),
        Offset(size.width - inset, size.height - inset),
        Offset(size.width - inset, size.height - arm - inset),
      ],
    ];
    for (final c in corners) {
      final path = Path()
        ..moveTo(c[0].dx, c[0].dy)
        ..lineTo(c[1].dx, c[1].dy)
        ..lineTo(c[2].dx, c[2].dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
