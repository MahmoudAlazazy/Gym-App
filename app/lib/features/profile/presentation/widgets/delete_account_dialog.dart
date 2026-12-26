import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';

/// The confirmation for deleting an account.
///
/// It owns the password field and the refusal line, so the controller is created
/// with the dialog and disposed with it, and a refused password leaves the
/// dialog open with the sentence that says nothing was deleted.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({
    required this.title,
    required this.body,
    required this.passwordLabel,
    required this.passwordNeeded,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.problemFor,
    required this.delete,
  });

  final String title;
  final String body;
  final String passwordLabel;
  final String passwordNeeded;
  final String confirmLabel;
  final String cancelLabel;
  final String Function(String code) problemFor;
  final Future<String?> Function(String password) delete;

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final TextEditingController _password = TextEditingController();
  String? _problem;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_password.text.trim().isEmpty) {
      setState(() => _problem = widget.passwordNeeded);
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    final code = await widget.delete(_password.text);
    if (!mounted) return;
    if (code == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _problem = widget.problemFor(code);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title:
          Text(widget.title, style: AppTypography.label.copyWith(fontSize: 16)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.body,
              style:
                  AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
          const SizedBox(height: 14),
          TextField(
            controller: _password,
            obscureText: true,
            enabled: !_busy,
            style: AppTypography.subtitle.copyWith(fontSize: 13),
            decoration: InputDecoration(
              labelText: widget.passwordLabel,
              labelStyle: AppTypography.caption.copyWith(fontSize: 12),
            ),
          ),
          if (_problem != null) ...[
            const SizedBox(height: 10),
            Text(_problem!,
                style: AppTypography.caption
                    .copyWith(fontSize: 11.5, color: AppColors.red)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(widget.cancelLabel,
              style: AppTypography.label.copyWith(fontSize: 13)),
        ),
        TextButton(
          onPressed: _busy ? null : _submit,
          child: Text(widget.confirmLabel,
              style: AppTypography.label
                  .copyWith(fontSize: 13, color: AppColors.red)),
        ),
      ],
    );
  }
}
