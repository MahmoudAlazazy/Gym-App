part of 'chat_thread_screen.dart';

extension _ChatThreadScreenStateSections on _ChatThreadScreenState {
  Widget _body(BuildContext context, ChatThreadCubit cubit, ChatThreadState state) {
    final l = AppLocalizations.of(context);
    final messages = state.messages;

    // A thread opens on its newest message, not on its first one. The list has
    // no size until the first frame with rows in it, so the jump waits for it.
    if (messages.isNotEmpty && !_landedOnNewest) {
      _landedOnNewest = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 6, 16, 8),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.hairline)),
              ),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 4),
                  _avatar(l),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(
                          widget.clientName.isEmpty ? l.clientNoName : widget.clientName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title.copyWith(fontSize: 15.5),
                        ),
                        const SizedBox(height: 2),
                        ScriptText(
                          messages.isEmpty
                              ? l.noMessagesYet
                              : l.chatLastMessage(DateLabels.time(messages.last.sentAt)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.textDim),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: state.hasFailed && messages.isEmpty
                  ? Center(
                      child: LoadErrorState(
                        title: l.loadErrorTitle,
                        message: l.loadErrorBody,
                        retryLabel: l.retry,
                        onRetry: state.busy ? null : cubit.load,
                      ),
                    )
                  : messages.isEmpty && state.pending.isEmpty
                      ? Center(
                          child: EmptyState(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: l.chatEmptyThread,
                          ),
                        )
                      : ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          children: _timeline(l, messages, state.pending),
                        ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: _recording
                  ? Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 9),
                        Text(_clock(_recordedSeconds),
                            style: AppTypography.title.copyWith(fontSize: 15, fontFeatures: const [])),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ScriptText(l.chatRecording,
                              style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textMuted)),
                        ),
                        GestureDetector(
                          onTap: _cancelRecording,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppColors.field,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: AppColors.hairline),
                            ),
                            alignment: Alignment.center,
                            child: ScriptText(l.chatCancel,
                                style: AppTypography.caption.copyWith(fontSize: 11.5)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _sendRecording,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            height: 40,
                            width: 46,
                            decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(11)),
                            child: const Icon(Icons.send_rounded, size: 17, color: Colors.white),
                          ),
                        ),
                      ],
                    )
                  : Row(
                children: [
                  GestureDetector(
                    onTap: _sendPhoto,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: const Icon(Icons.image_outlined, size: 19, color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: _startRecording,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      width: 40,
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: const Icon(Icons.mic_none_rounded, size: 19, color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Center(
                        child: TextField(
                          controller: _text,
                          style: AppTypography.label.copyWith(fontSize: 14),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            hintText: l.chatHint,
                            hintStyle: AppTypography.subtitle
                                .copyWith(fontSize: 13, color: AppColors.placeholder),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _send,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: AppColors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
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

  Widget _pendingBubble(AppLocalizations l, PendingMessage local) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ScriptText(
            '${l.chatYou} · ${local.failed ? l.chatSendFailed : l.chatSending}',
            style: AppTypography.caption.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: local.failed ? AppColors.red : Colors.white70,
            ),
          ),
          const SizedBox(height: 4),
          // A uniform border with a bar on one edge: Flutter cannot paint a
          // border whose sides differ once the corners are rounded, and the
          // bubble is rounded. The bar sits on top of the edge it marks, so the
          // bubble looks the same and debug builds stop asserting.
          Container(
            constraints: const BoxConstraints(maxWidth: 300),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0x1AE6171F),
              borderRadius: const BorderRadiusDirectional.horizontal(start: Radius.circular(12)),
              border: Border.all(color: const Color(0x4DE6171F)),
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                  child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (local.isImage)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      Uint8List.fromList(local.localBytes!),
                      width: 220,
                      fit: BoxFit.cover,
                      cacheWidth:
                          (220 * MediaQuery.of(context).devicePixelRatio).round(),
                    ),
                  )
                else if (local.isAudio)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.mic_rounded, size: 16, color: Colors.white70),
                      const SizedBox(width: 8),
                      ScriptText(
                        '${l.chatVoiceNote} · ${_clockText(local.seconds)}',
                        style: AppTypography.caption.copyWith(fontSize: 10, color: Colors.white70),
                      ),
                    ],
                  )
                else
                  ScriptText(
                    local.body,
                    style: AppTypography.bodyText.copyWith(fontSize: 13.5, color: Colors.white),
                  ),
                if (local.failed)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: GestureDetector(
                      onTap: () => _cubit?.retry(local),
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.refresh_rounded, size: 14, color: AppColors.red),
                          const SizedBox(width: 4),
                          ScriptText(l.retry,
                              style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.red)),
                        ],
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white54),
                        ),
                        const SizedBox(width: 6),
                        ScriptText(l.chatSending,
                            style: AppTypography.caption.copyWith(fontSize: 10, color: Colors.white54)),
                      ],
                    ),
                  ),
              ],
                  ),
                ),
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: 0,
                  child: Container(width: 2, color: local.failed ? AppColors.red : AppColors.red),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
        ],
      ),
    );
  }
}
