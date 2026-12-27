import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// The transfer-receipt step, shared by the two places that ask for one: coach
/// registration, where the file really is stored, and the membership demo,
/// where it is only previewed.
///
/// One widget on purpose. The picking, the preview, the replace and the error
/// line are the same in both, so turning the demo into a real flow later is a
/// data-layer change and not a rebuild of this.
class ReceiptPicker extends StatelessWidget {
  const ReceiptPicker({
    super.key,
    required this.onTap,
    required this.pickLabel,
    required this.busyLabel,
    required this.attachedLabel,
    required this.readyLabel,
    this.changeLabel,
    this.hint,
    this.actionLabel,
    this.thumbnail,
    this.fileName,
    this.picked = false,
    this.busy = false,
    this.error,
  });

  /// Called for the first pick and for the replace, so both go through the same
  /// path.
  final VoidCallback onTap;

  /// What the empty slot says.
  final String pickLabel;
  final String busyLabel;

  /// Shown once something is picked but before a name is known.
  final String attachedLabel;

  /// The line under a picked receipt.
  final String readyLabel;

  /// Replaces the picked receipt. Null hides it, for a receipt that is already
  /// sent and can no longer be swapped on this screen.
  final String? changeLabel;

  /// A second line under the empty slot, saying what kind of file is expected.
  final String? hint;

  /// The trailing word on the empty slot, so the row reads as something to do.
  final String? actionLabel;

  /// The picked image's own bytes, or null for a PDF or nothing picked yet.
  final Uint8List? thumbnail;
  final String? fileName;
  final bool picked;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            height: thumbnail == null ? (hint == null ? 58 : 70) : 148,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceSunken,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: picked ? AppColors.green : AppColors.surfaceRaised),
            ),
            child: Row(
              children: [
                if (thumbnail != null) ...[
                  // What he picked, before he sends it: a receipt he cannot read
                  // is a receipt the reviewer cannot read.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      thumbnail!,
                      width: 96,
                      height: 120,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                ] else ...[
                  Icon(
                      picked
                          ? Icons.check_circle_outline
                          : Icons.upload_file_outlined,
                      size: 18,
                      color: picked ? AppColors.green : AppColors.textMuted),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          busy
                              ? busyLabel
                              : picked
                                  ? (fileName ?? attachedLabel)
                                  : pickLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              AppTypography.bodyText.copyWith(fontSize: 13.5)),
                      if (picked) ...[
                        const SizedBox(height: 4),
                        Text(readyLabel,
                            style: AppTypography.caption.copyWith(
                                fontSize: 11.5, color: AppColors.green)),
                      ] else if (hint != null) ...[
                        const SizedBox(height: 3),
                        Text(hint!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style:
                                AppTypography.caption.copyWith(fontSize: 11.5)),
                      ],
                    ],
                  ),
                ),
                if (picked && changeLabel != null)
                  Text(changeLabel!,
                      style: AppTypography.label
                          .copyWith(fontSize: 12, color: AppColors.red))
                else if (!picked && actionLabel != null)
                  Text(actionLabel!,
                      style: AppTypography.label
                          .copyWith(fontSize: 12, color: AppColors.red)),
              ],
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 10),
          Text(error!,
              style: AppTypography.caption
                  .copyWith(fontSize: 12, color: AppColors.red)),
        ],
      ],
    );
  }
}
