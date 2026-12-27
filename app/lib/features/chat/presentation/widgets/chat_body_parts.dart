import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_photo.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/pull_to_refresh.dart';
import '../../domain/entities/chat_message.dart';
import 'chat_bubble.dart';
import 'chat_recording_bar.dart';

/// The chat screen, cut into the parts it is made of: the header with the
/// coach's name and the line that says when the thread was read, the thread
/// itself, the presence and queue lines, and the composer.
///
/// They were the body of the screen's build. Same pixels, moved out.

/// The back arrow, the coach's name, and, when the socket is down, the line
/// that says when the thread was last read.
class ChatHeader extends StatelessWidget {
  const ChatHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.statusLine,
    this.avatarUrl,
    this.lastMessageLine,
  });

  final String title;
  final VoidCallback onBack;

  /// Null while the thread is live: a live screen needs no apology.
  final String? statusLine;

  /// The coach's own picture when the API carries one. Null draws the artwork
  /// bundled in the app, the same picture his cards show.
  final String? avatarUrl;

  /// "Last message 18:26": what the thread's newest message was, so the header
  /// says something true instead of an apology. Null falls back to the status
  /// line.
  final String? lastMessageLine;

  @override
  Widget build(BuildContext context) {
    final line = lastMessageLine ?? statusLine;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 30, 16, 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        children: [
          BackChevron(onTap: onBack),
          const SizedBox(width: 4),
          ClipOval(
            child: SizedBox(
              width: 36,
              height: 36,
              child: CoachPhoto(url: avatarUrl),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.screenTitle
                      .copyWith(fontSize: 19, height: 1.0),
                ),
                if (line != null) ...[
                  const SizedBox(height: 3),
                  ScriptText(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                        fontSize: 10.5, color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The thread: the failure state, the empty state, or the messages, newest at
/// the bottom.
class ChatThreadArea extends StatelessWidget {
  const ChatThreadArea({
    super.key,
    required this.l,
    required this.messages,
    required this.showReceipts,
    required this.failure,
    required this.onRetry,
    required this.progressFor,
    required this.onMenu,
    required this.onLoadOlder,
    this.onRefresh,
  });

  final AppLocalizations l;
  final List<ChatMessage> messages;

  /// False in a demo thread: a demo message never came from a server, so it
  /// carries no read receipt.
  final bool showReceipts;

  /// The last failure, when there was one. Null on a thread that loaded.
  final AppFailure? failure;
  final VoidCallback? onRetry;
  final double? Function(String? clientToken) progressFor;
  final void Function(ChatMessage message) onMenu;
  final VoidCallback onLoadOlder;

  /// Reads the thread again, on a pull. The list is anchored to the bottom, so
  /// the pull is at that end. Null when there is no thread to read.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final problem = failure;
    if (problem != null) {
      return Center(
        child: LoadErrorState(
          // The server's own answer when it gave one: a refused chat is not a
          // dead connection, and saying so sends him to his Wi-Fi for a problem
          // that is not there.
          title: problem.isNetwork ? l.loadErrorTitle : l.chatRefusedTitle,
          message: problem.isNetwork ? l.loadErrorBody : problem.message,
          retryLabel: l.retry,
          onRetry: onRetry,
        ),
      );
    }
    if (messages.isEmpty) {
      return Center(
        child: EmptyState(
          icon: Icons.chat_bubble_outline_rounded,
          title: l.chatEmptyTitle,
          body: l.chatEmpty,
        ),
      );
    }
    // Anchored to the bottom like a real thread: the latest message sits just
    // above the input, and a short conversation does not float at the top of an
    // empty screen. The list is reversed, so the oldest end is the far one:
    // reaching it asks the cubit for the page before. Nothing is added to the
    // screen to do it.
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        if (metrics.axis == Axis.vertical &&
            metrics.pixels >= metrics.maxScrollExtent - 240) {
          onLoadOlder();
        }
        return false;
      },
      child: PullToRefresh(
        onRefresh: onRefresh,
        child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        reverse: true,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        itemCount: messages.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final message = messages[messages.length - 1 - index];
          return ChatBubble(
            message: message,
            showReceipts: showReceipts,
            uploadProgress: progressFor(message.clientToken),
            onMenu: () => onMenu(message),
          );
        },
      )),
    );
  }
}

/// The line that says the other phone is typing.
class ChatTypingLine extends StatelessWidget {
  const ChatTypingLine({super.key, required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, right: 20, left: 20),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(10),
          ),
          child: ScriptText(l.chatTyping,
              style: AppTypography.caption
                  .copyWith(fontSize: 11, color: AppColors.textSecondary)),
        ),
      ),
    );
  }
}

/// The count of messages that have not reached the server, with the one tap
/// that tries again. They never show as sent.
class ChatQueuedBar extends StatelessWidget {
  const ChatQueuedBar({
    super.key,
    required this.l,
    required this.queued,
    required this.onRetry,
  });

  final AppLocalizations l;
  final int queued;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      color: AppColors.surfaceRaised,
      child: Row(
        children: [
          Expanded(
            child: Text(l.chatQueued(queued),
                style: AppTypography.caption
                    .copyWith(fontSize: 11.5, color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: AppColors.red,
            ),
            child: Text(l.retry,
                style: AppTypography.label
                    .copyWith(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

/// The composer: attach, hold to record, the field, and send. While a voice
/// note is being recorded it becomes the recording bar instead, because
/// nothing typed now would be part of the note.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.l,
    required this.text,
    required this.uploading,
    required this.enabled,
    required this.canSend,
    required this.recording,
    required this.recordedSeconds,
    required this.maxVoiceSeconds,
    required this.onAttach,
    required this.onStartRecording,
    required this.onCancelRecording,
    required this.onSendRecording,
    required this.onChanged,
    required this.onSend,
  });

  final AppLocalizations l;
  final TextEditingController text;
  final bool uploading;

  /// A thread that never loaded has nowhere to send to, so the field is off
  /// until it does instead of taking the words and failing quietly.
  final bool enabled;
  final bool canSend;
  final bool recording;
  final int recordedSeconds;
  final int maxVoiceSeconds;
  final VoidCallback onAttach;
  final VoidCallback onStartRecording;
  final VoidCallback onCancelRecording;
  final VoidCallback onSendRecording;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: recording
          ? ChatRecordingBar(
              seconds: recordedSeconds,
              maxSeconds: maxVoiceSeconds,
              onCancel: onCancelRecording,
              onSend: onSendRecording,
            )
          : Row(
              children: [
                IconButton(
                  onPressed: uploading ? null : onAttach,
                  tooltip: l.chatAttachPhoto,
                  icon: uploading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_photo_alternate_outlined,
                          size: 21, color: AppColors.textSecondary),
                ),
                // The one control this composer gained: hold the room, speak,
                // then send or throw the note away.
                IconButton(
                  onPressed: uploading ? null : onStartRecording,
                  tooltip: l.chatRecordVoice,
                  icon: const Icon(Icons.mic_none_rounded,
                      size: 21, color: AppColors.textSecondary),
                ),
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
                      controller: text,
                      enabled: enabled,
                      style: AppTypography.label.copyWith(fontSize: 14),
                      onChanged: onChanged,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: l.chatHint,
                        hintStyle: AppTypography.subtitle.copyWith(
                            fontSize: 13, color: AppColors.placeholder),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 46,
                  width: 46,
                  child: ElevatedButton(
                    onPressed: canSend ? onSend : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      disabledBackgroundColor: AppColors.surfaceRaised,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                    ),
                    child: Icon(Icons.send_rounded,
                        size: 20,
                        color: canSend ? Colors.white : AppColors.textMuted),
                  ),
                ),
              ],
            ),
    );
  }
}
