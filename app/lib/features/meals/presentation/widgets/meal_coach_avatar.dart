import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/widgets/remote_photo.dart';

class MealCoachAvatar extends StatelessWidget {
  const MealCoachAvatar({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: const BoxDecoration(
          color: AppColors.surfaceAlt, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? const Icon(Icons.person, size: 18, color: AppColors.textDim)
          : RemotePhoto(url!, fit: BoxFit.cover),
    );
  }
}
