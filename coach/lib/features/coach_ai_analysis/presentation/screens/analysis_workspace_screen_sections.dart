part of 'analysis_workspace_screen.dart';

extension _AnalysisWorkspaceScreenStateSections on _AnalysisWorkspaceScreenState {
  Widget _playerControls(AppLocalizations l) {
    final video = _video;
    final playing = video?.value.isPlaying ?? false;
    final duration = video?.value.duration ?? Duration.zero;
    return Column(
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: _togglePlay,
              child: Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(color: AppColors.redGlow, shape: BoxShape.circle),
                child: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Flexible, not fixed: on a narrow phone the chips to the right of it
            // take the width, and a fixed stamp pushed the row 43 pixels past the
            // edge.
            Flexible(
              child: ScriptText(
                '${_stamp(_position.inMilliseconds)} / ${_stamp(duration.inMilliseconds)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 6),
            _chip(
              label: l.analysisOverlay,
              active: _overlayOn,
              onTap: () => setState(() => _overlayOn = !_overlayOn),
            ),
            const SizedBox(width: 6),
            _chip(
              label: _speed == 1 ? '1x' : '0.5x',
              active: _speed != 1,
              onTap: () {
                final next = _speed == 1 ? 0.5 : 1.0;
                setState(() => _speed = next);
                _video?.setPlaybackSpeed(next);
              },
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => setState(() => _fullscreen = true),
              child: const Icon(Icons.fullscreen_rounded, size: 20, color: AppColors.textSecondary),
            ),
          ],
        ),
        if (widget.formCheck.exercise != null && widget.formCheck.exercise!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          ScriptText(
            widget.formCheck.exercise!.trim(),
            style: AppTypography.sectionTitle.copyWith(fontSize: 17),
          ),
        ],
        if (widget.formCheck.note != null && widget.formCheck.note!.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          ScriptText(
            widget.formCheck.note!.trim(),
            style: AppTypography.bodyText
                .copyWith(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }

  Widget _analyseCard(AppLocalizations l, AnalysisText text) {
    final exercise = _controller.exercise;
    final running = _controller.running;
    final progress = _controller.progress;
    final report = _controller.report;

    return SectionCard(
      title: l.analysisFindings,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(
            exercise == null ? l.analysisChooseExerciseBody : l.analysisReadyBody,
            style: AppTypography.bodyText.copyWith(fontSize: 13, color: AppColors.textSecondary),
          ),
          if (exercise == null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final spec in ExerciseSpec.catalog)
                  _chip(
                    label: text.exerciseLabel(spec),
                    active: _controller.exercise?.id == spec.id,
                    onTap: () => _controller.chooseExercise(spec),
                  ),
              ],
            ),
          ],
          if (running) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress.fraction <= 0 ? null : progress.fraction,
                      minHeight: 6,
                      backgroundColor: AppColors.surfaceAlt,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.red),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ScriptText(
                  '${progress.percent}%',
                  style: AppTypography.caption.copyWith(fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ScriptText(
              text.stage(progress.stage),
              style: AppTypography.caption.copyWith(fontSize: 11.5, color: AppColors.textDim),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _controller.cancel,
              child: ScriptText(
                l.analysisCancel,
                style: AppTypography.label.copyWith(fontSize: 12.5, color: AppColors.red),
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            PrimaryButton(
              label: report == null ? l.analysisAnalyze : l.analysisRetry,
              onPressed: _controller.canAnalyse ? () => _controller.analyse() : null,
            ),
          ],
          if (_controller.hasFailed && !running) ...[
            const SizedBox(height: 8),
            ScriptText(
              l.analysisFailedToStart,
              style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.red),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _reportBody(AppLocalizations l, AnalysisText text, AnalysisReport report) {
    final blocked = report.limitations.where((limitation) => limitation.blocksAnalysis);
    return [
      if (blocked.isNotEmpty)
        SectionCard(
          title: l.analysisLimitations,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final limitation in blocked)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: ScriptText(
                    text.limitation(limitation),
                    style: AppTypography.bodyText.copyWith(fontSize: 13),
                  ),
                ),
              const SizedBox(height: 8),
              PrimaryButton(
                label: l.analysisRetry,
                onPressed: _controller.canAnalyse ? () => _controller.analyse() : null,
              ),
            ],
          ),
        )
      else ...[
        _summary(l, text, report),
        const SizedBox(height: 12),
        SectionCard(
          title: l.analysisTimeline,
          child: AnalysisTimeline(
            report: report,
            position: _position,
            duration: _video?.value.duration ?? report.clipDuration,
            onSeek: _seek,
            onIssueTap: (issue) => _seek(Duration(milliseconds: issue.timestampMs)),
            stampLabel: text.stamp,
          ),
        ),
        const SizedBox(height: 12),
        AnalysisFindings(cubit: _controller, text: text, report: report, onSeek: _seek),
        if (report.positives.isNotEmpty || report.improvements.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionCard(
            title: l.analysisObservations,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final code in report.positives)
                  _bullet(text.positive(code), AppColors.greenBright),
                for (final code in report.improvements)
                  _bullet(text.improvement(code), AppColors.gold),
              ],
            ),
          ),
        ],
        if (report.limitations.where((l) => !l.blocksAnalysis).isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionCard(
            title: l.analysisLimitations,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final limitation in report.limitations.where((l) => !l.blocksAnalysis))
                  _bullet(text.limitation(limitation), AppColors.textDim),
                if (!_controller.hasPoses)
                  _bullet(l.analysisPoseSessionOnly, AppColors.textDim),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        AnalysisReviewSection(
          cubit: _controller,
          text: text,
          position: _position,
          onSeek: _seek,
          onSend: widget.onSend,
        ),
      ],
    ];
  }
}
