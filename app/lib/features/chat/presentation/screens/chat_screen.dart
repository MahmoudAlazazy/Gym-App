import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/chat_message.dart';
import '../chat_controller.dart';

/// The client's thread with his coach, from `chat_messages`.
///
/// Sending is real: the field clears only after the insert returns, and a failed
/// send keeps the words and says why. In demo mode nothing is sent and the badge
/// says so, because a bubble that looks sent but never left is the worst of both.
class ChatScreen extends StatefulWidget {
  const ChatScreen(
      {super.key, this.controller, this.coachName, this.onCheckInMeal});

  final ChatController? controller;
  final String? coachName;

  /// Opens the meal check-in from the conversation. Null when the screen is
  /// shown without a way to log a meal.
  final VoidCallback? onCheckInMeal;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  bool _sending = false;
  DateTime? _loadedAt;

  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) {
      controller.load().then((_) {
        if (mounted) setState(() => _loadedAt = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<ChatMessage> get _messages => widget.controller?.messages ?? _demoMessages;

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    final controller = widget.controller;
    setState(() => _sending = true);
    if (controller == null || controller.isDemo) {
      // Demo: nothing leaves the phone.
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).demoNothingSaved)),
      );
      return;
    }
    final ok = await controller.send(body);
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) _loadedAt = DateTime.now();
    });
    if (ok) {
      _text.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).chatFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    final demo = controller == null || controller.isDemo;
    final body = _body(l, demo);
    if (controller == null) return body;
    return AnimatedBuilder(animation: controller, builder: (_, __) => _body(l, demo));
  }

  Widget _body(AppLocalizations l, bool demo) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 34, 12, 10),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ScriptText(widget.coachName ?? l.chatTitle,
                        style: AppTypography.screenTitle.copyWith(fontSize: 22, height: 0.95)),
                  ),
                  if (widget.onCheckInMeal != null)
                    IconButton(
                      onPressed: widget.onCheckInMeal,
                      tooltip: l.mealCheckIn,
                      icon: const Icon(Icons.restaurant_outlined,
                          size: 21, color: AppColors.textSecondary),
                    ),
                  if (demo) DemoBadge(text: l.demoBadge),
                ],
              ),
            ),
            // Live: no line at all, because a live screen needs no apology.
            // If the socket drops, the thread stays and the line comes back
            // saying when it was last read.
            if (!(widget.controller?.live ?? false))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  _loadedAt == null
                      ? l.chatNotLive
                      : l.chatLoadedAt(
                          '${_loadedAt!.hour.toString().padLeft(2, '0')}:'
                          '${_loadedAt!.minute.toString().padLeft(2, '0')}'),
                  style: AppTypography.caption.copyWith(fontSize: 10.5, color: AppColors.textMuted),
                ),
              ),
            Expanded(
              child: widget.controller?.failure != null
                  ? Center(
                      child: LoadErrorState(
                        title: l.loadErrorTitle,
                        message: l.loadErrorBody,
                        retryLabel: l.retry,
                        onRetry: widget.controller!.busy
                            ? null
                            : () => widget.controller!.load(),
                      ),
                    )
                  : _messages.isEmpty
                  ? Center(
                      child: EmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: l.chatEmptyTitle,
                        body: l.chatEmpty,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      itemCount: _messages.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _bubble(_messages[index]),
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: TextField(
                        controller: _text,
                        style: AppTypography.label.copyWith(fontSize: 14),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: l.chatHint,
                          hintStyle: AppTypography.subtitle
                              .copyWith(fontSize: 13, color: AppColors.placeholder),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 46,
                    width: 84,
                    child: ElevatedButton(
                      onPressed: _sending ? null : _send,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        disabledBackgroundColor: AppColors.surfaceRaised,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(l.chatSend,
                          style: AppTypography.label
                              .copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(ChatMessage message) {
    final mine = message.fromMe;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
        decoration: BoxDecoration(
          color: mine ? AppColors.red : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
        ),
        // Contrast, measured rather than eyeballed: white on #E6171F is 4.66:1
        // and the incoming #DCDCDE on #232323 is 10.8:1, both at or above the
        // WCAG AA 4.5:1 for body text. The old grey on red was 1.70:1.
        child: ScriptText(message.body,
            style: AppTypography.subtitle.copyWith(
              fontSize: 13,
              height: 1.4,
              color: mine ? Colors.white : const Color(0xFFDCDCDE),
            )),
      ),
    );
  }
}

/// With no backend: a short exchange so the layout is reviewable, labelled demo.
final _demoMessages = [
  ChatMessage(
    id: 'demo-1',
    body: 'جاهز لبكرة؟ يوم دفع، أربع سِت على البنش.',
    sentAt: DateTime(2026, 12, 13, 18, 4),
    fromMe: false,
  ),
  ChatMessage(
    id: 'demo-2',
    body: 'جاهز. نفس الوزن بتاع الأسبوع اللي فات؟',
    sentAt: DateTime(2026, 12, 13, 18, 9),
    fromMe: true,
  ),
];
