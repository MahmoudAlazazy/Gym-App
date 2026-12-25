import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../chat_format.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/chat_message.dart';
import 'chat_media_widgets.dart';

/// One row of the thread: his bubble or the coach's, with what it carried
/// (text, a picture, a clip, a voice note, a file) and how far it got.
///
/// It holds no state and asks the network for nothing: the upload progress and
/// the long-press menu come from the screen, which owns the cubit.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.message,
    required this.showReceipts,
    this.uploadProgress,
    this.onMenu,
  });

  final ChatMessage message;
  final bool showReceipts;

  /// 0 to 1 while a file is on its way, null when nothing is uploading.
  final double? uploadProgress;

  /// A long press: the screen decides what a delete means here.
  final VoidCallback? onMenu;

  /// HH:MM for the line above an outgoing bubble. The row's own time, so two
  /// messages a minute apart read apart.
  static String _clock(DateTime at) =>
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => _bubble(context);

  /// Whether this message carries something the media widget draws rather than
  /// a line of text.
  bool _showsMediaFor(ChatMessage message) =>
      (message.hasAttachment || message.localBytes != null) &&
      (message.mediaUrl != null || message.localBytes != null) &&
      (message.isImage || message.isVideo || message.isAudio);

  /// A message that was taken back from both sides: one quiet row where it was,
  /// because the conversation still needs to show that something was there.
  Widget _deletedBubble(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Align(
      alignment: message.fromMe
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.block, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            ScriptText(l.chatDeleted,
                style: AppTypography.caption.copyWith(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _bubble(BuildContext context) {
    if (message.isDeleted) return _deletedBubble(context);
    final mine = message.fromMe;
    final media = _showsMediaFor(message);
    return GestureDetector(
      onLongPress: () => onMenu?.call(),
      child: Align(
        alignment: mine
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Only the sender's side is labelled: there is one person on the
            // other end of a client's thread, so his name over every bubble
            // would be noise. The coach's own thread labels both sides because
            // a coach talks to many clients.
            if (mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: ScriptText(
                  '${AppLocalizations.of(context).chatYou} · ${_clock(message.sentAt)}',
                  style: AppTypography.caption.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFFF5A60),
                  ),
                ),
              ),
            Container(
              constraints: const BoxConstraints(maxWidth: 300),
          // A photo or a clip is the bubble: no frame of padding on its sides or
          // above it, only the strip under it that the words and the tick sit in.
          padding:
              media ? EdgeInsets.zero : const EdgeInsets.fromLTRB(12, 9, 12, 9),
          clipBehavior: media ? Clip.antiAlias : Clip.none,
          decoration: BoxDecoration(
            color: mine ? const Color(0x1AE6171F) : const Color(0xFF141414),
            borderRadius: mine
                ? const BorderRadiusDirectional.only(
                    topStart: Radius.circular(12),
                    topEnd: Radius.circular(12),
                    bottomStart: Radius.circular(12),
                  )
                : const BorderRadiusDirectional.horizontal(
                    end: Radius.circular(12)),
            border: Border.all(
              color: mine ? const Color(0x4DE6171F) : const Color(0xFF3A3A3D),
              width: 2,
            ),
          ),
          // Contrast, measured rather than eyeballed: white on #E6171F is 4.66:1
          // and the incoming #DCDCDE on #232323 is 10.8:1, both at or above the
          // WCAG AA 4.5:1 for body text. The old grey on red was 1.70:1.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (message.hasAttachment)
                media
                    // The tick rides on the picture when there are no words under
                    // it: a bubble-coloured strip under a clip is a red band that
                    // says nothing.
                    ? Stack(
                        children: [
                          _media(context),
                          if (mine && showReceipts && message.body.isEmpty)
                            PositionedDirectional(
                              bottom: 6,
                              end: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black45,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: _tick(context, message.receipt),
                              ),
                            ),
                        ],
                      )
                    : _attachment(context),
              if (message.body.isNotEmpty)
                Container(
                  // Under a picture the words sit on the same dark strip whatever
                  // the bubble is: a caption is never a band of the sender's colour.
                  color: media ? AppColors.surfaceRaised : null,
                  padding: media
                      ? const EdgeInsets.fromLTRB(12, 7, 12, 9)
                      : EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScriptText(message.body,
                          style: AppTypography.subtitle.copyWith(
                            fontSize: 13,
                            height: 1.4,
                            color: media || !mine
                                ? const Color(0xFFDCDCDE)
                                : Colors.white,
                          )),
                      // The sender's tick reads the row's own timestamps, so it can
                      // only say what actually happened to that message. Demo
                      // bubbles carry no tick at all: nothing was sent, so there is
                      // nothing to report.
                      if (mine && showReceipts) ...[
                        const SizedBox(height: 3),
                        _tick(context, message.receipt),
                      ],
                    ],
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

  /// The picture or the clip itself, edge to edge in the bubble.
  Widget _media(BuildContext context) {
    final l = AppLocalizations.of(context);
    final local = message.localBytes;
    if (message.isAudio) {
      // The note the user just recorded is on screen while it uploads, timed by
      // the recorder; the one that came back from the server plays.
      if (local != null) {
        return _pendingNote(context, l);
      }
      return ChatVoiceNote(
        url: message.mediaUrl!,
        mine: message.fromMe,
        label: l.chatVoiceNote,
        knownSeconds: message.attachmentDurationS,
        unavailable: l.chatVoiceUnavailable,
      );
    }
    if (local != null) {
      // The file the user just picked, drawn from its own bytes: the picture is
      // on screen while the upload is still running.
      final progress = uploadProgress;
      if (message.isImage) {
        return Stack(
          children: [
            Image.memory(local, width: 240, fit: BoxFit.cover),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _uploadBar(context, progress, mine: message.fromMe),
            ),
          ],
        );
      }
      return SizedBox(
        width: 240,
        height: 140,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 34),
            Icon(Icons.videocam_outlined,
                size: 22,
                color: message.fromMe ? Colors.white : const Color(0xFFDCDCDE)),
            const SizedBox(height: 8),
            Text(
              l.chatSendingClip,
              style: AppTypography.caption.copyWith(
                  fontSize: 11,
                  color:
                      message.fromMe ? Colors.white : const Color(0xFFDCDCDE)),
            ),
            const Spacer(),
            _uploadBar(context, progress, mine: message.fromMe),
          ],
        ),
      );
    }
    final url = message.mediaUrl!;
    if (message.isImage) {
      // A picture in a thread is read more than once, so it is kept on the
      // phone instead of fetched again on every rebuild.
      return CachedNetworkImage(
        imageUrl: url,
        width: 240,
        fit: BoxFit.cover,
        memCacheWidth: 480,
        placeholder: (_, __) => const SizedBox(width: 240, height: 140),
        errorWidget: (_, __, ___) => SizedBox(
          width: 240,
          height: 140,
          child: Center(
              child: _fileRow(
                  context, l.chatImageUnavailable, Icons.broken_image_outlined,
                  mine: message.fromMe)),
        ),
      );
    }
    return ChatClipBubble(url: url, mine: message.fromMe);
  }

  /// A file that has no picture to show, and a picture that failed to load: a
  /// named row, because what was sent still has to be readable.
  Widget _attachment(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (message.isImage) {
      return _fileRow(
          context, l.chatImageUnavailable, Icons.broken_image_outlined,
          mine: message.fromMe);
    }
    if (message.isVideo) {
      return _fileRow(context, l.chatVideoUnavailable, Icons.videocam_outlined,
          mine: message.fromMe);
    }
    return _fileRow(
        context, message.attachmentName ?? message.body, Icons.attach_file,
        mine: message.fromMe);
  }

  /// The note on its way up: the length it recorded and how much of it has
  /// gone. It is a row and not a player because there is nothing to play yet.
  Widget _pendingNote(BuildContext context, AppLocalizations l) {
    final mine = message.fromMe;
    final ink = mine ? Colors.white : const Color(0xFFDCDCDE);
    final progress = uploadProgress;
    return SizedBox(
      width: 210,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
            child: Row(
              children: [
                Icon(Icons.mic_none_rounded, size: 18, color: ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l.chatVoiceNote} · ${chatClockText(message.attachmentDurationS ?? 0)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption
                        .copyWith(fontSize: 11, color: ink),
                  ),
                ),
              ],
            ),
          ),
          _uploadBar(context, progress, mine: mine),
        ],
      ),
    );
  }

  /// How much of the file has gone up: a bar and the number, never a spinner
  /// that cannot say whether the upload is moving at all.
  Widget _uploadBar(BuildContext context, double? progress,
      {required bool mine}) {
    final value = progress ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor: (mine ? Colors.white : Colors.black)
                    .withValues(alpha: 0.25),
                valueColor: AlwaysStoppedAnimation<Color>(
                    mine ? Colors.white : AppColors.red),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text('${(value * 100).round()}%',
              style: AppTypography.caption.copyWith(
                  fontSize: 10,
                  color: mine ? Colors.white : const Color(0xFFDCDCDE))),
        ],
      ),
    );
  }

  Widget _fileRow(BuildContext context, String name, IconData icon,
      {required bool mine}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ScriptText(name,
              style: AppTypography.caption.copyWith(
                fontSize: 12,
                color: mine ? Colors.white : const Color(0xFFDCDCDE),
              )),
        ),
        const SizedBox(width: 6),
        Icon(icon,
            size: 16, color: mine ? Colors.white : const Color(0xFFDCDCDE)),
      ],
    );
  }

  /// Sent, delivered, read, or not sent at all. A queued message shows a clock,
  /// never a tick, because it has not reached the server.
  Widget _tick(BuildContext context, MessageReceipt receipt) {
    final l = AppLocalizations.of(context);
    final (icon, color, label) = switch (receipt) {
      MessageReceipt.failed => (
          Icons.schedule,
          Colors.white70,
          l.receiptNotSent
        ),
      MessageReceipt.sent => (Icons.check, Colors.white70, l.receiptSent),
      MessageReceipt.delivered => (
          Icons.done_all,
          Colors.white70,
          l.receiptDelivered
        ),
      MessageReceipt.read => (
          Icons.done_all,
          AppColors.greenBright,
          l.receiptRead
        ),
    };
    return Semantics(
      label: label,
      child: Icon(icon, size: 13, color: color),
    );
  }
}

/// A length as mm:ss, for a clip or a voice note.
