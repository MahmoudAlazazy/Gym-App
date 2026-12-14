import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/state/controller.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../notifications/domain/repositories/notification_presenter.dart';
import '../domain/entities/coach_application.dart';
import '../domain/usecases/submit_coach_application.dart';
import '../domain/usecases/upload_coach_document.dart';
import 'coach_application_controller.dart';
import 'screens/become_coach_screen.dart';
import 'screens/coach_registration_screen.dart';
import 'screens/coach_registration_success_screen.dart';

/// Intro -> registration -> success, with the real submit in the middle.
///
/// The state lives in [CoachApplicationController], handed down through
/// [ControllerScope]; this widget only maps that state to screens and turns the
/// controller's error code into words in the user's language.
///
/// The success screen is only reached when the application was actually written
/// and set to pending. If the write fails, the applicant stays on the form and
/// sees the provider's own message; nothing pretends to have been saved.
class CoachApplicationFlow extends StatefulWidget {
  const CoachApplicationFlow({
    super.key,
    required this.submitApplication,
    this.uploadDocument,
    this.onDone,
    this.initialStep,
    this.initial,
    this.notifications,
  });

  final SubmitCoachApplication? submitApplication;
  final UploadCoachDocument? uploadDocument;
  final VoidCallback? onDone;

  /// The permission ask that follows a real submission. Null where there is no
  /// notification surface to ask about.
  final NotificationPresenter? notifications;

  /// Design review and goldens only; the app always starts at the intro.
  final int? initialStep;
  final CoachApplication? initial;

  @override
  State<CoachApplicationFlow> createState() => _CoachApplicationFlowState();
}

class _CoachApplicationFlowState extends State<CoachApplicationFlow> {
  late final CoachApplicationController _controller = CoachApplicationController(
    widget.submitApplication,
    initialStep: widget.initialStep,
    presenter: widget.notifications,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Picks a document with the platform picker and stores it in the private
  /// bucket. Cancelling returns null and changes nothing; a failure throws so
  /// the form can show it.
  Future<StoredDocument?> _pickAndUpload() async {
    final picked = await const DocumentPicker().pick();
    if (picked == null) return null;
    if (picked.bytes.length > DocumentPicker.maxBytes) {
      throw const AppException('the file is larger than 10 MB', code: 'too-large');
    }
    final upload = widget.uploadDocument;
    if (upload == null) {
      throw const AppException('no storage configured', code: 'demo');
    }
    final path = await upload(bytes: picked.bytes, extension: picked.extension);
    return StoredDocument(
      path: path,
      name: picked.name,
      bytes: picked.bytes,
      extension: picked.extension,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ControllerScope<CoachApplicationController>(
      controller: _controller,
      child: Builder(
        builder: (context) {
          // depends on the scope: the tree rebuilds when the controller notifies
          final controller = ControllerScope.of<CoachApplicationController>(context);
          final t = AppLocalizations.of(context);
          final error = switch (controller.error) {
            null => null,
            CoachFlowError.demo => t.demoNothingSaved,
            CoachFlowError.incomplete => t.incompleteApplication,
            CoachFlowError.failed =>
              '${t.saveFailed} (${controller.detail ?? ''})'.trim(),
          };
          return Stack(
            children: [
              switch (controller.page) {
                0 => BecomeCoachScreen(onRegister: controller.openRegistration),
                1 => CoachRegistrationScreen(
                    initial: widget.initial,
                    onSubmit: controller.submit,
                    onPickDocument: _pickAndUpload,
                  ),
                _ => CoachRegistrationSuccessScreen(
                    onGoToDashboard:
                        widget.onDone ?? () => Navigator.of(context).maybePop(),
                  ),
              },
              if (controller.busy)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0xAA000000),
                    child: Center(child: CircularProgressIndicator(color: AppColors.red)),
                  ),
                ),
              if (error != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: AppColors.wineDeep,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.red),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('${t.notSaved}: $error',
                              style: AppTypography.caption.copyWith(
                                  fontSize: 12, color: AppColors.textPrimary)),
                        ),
                        IconButton(
                          onPressed: controller.dismissError,
                          icon: const Icon(Icons.close, size: 16),
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
