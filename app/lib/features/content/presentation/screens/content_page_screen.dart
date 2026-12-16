import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/ui/widgets/load_states.dart';
import 'package:gym_app/core/ui/widgets/screen_header.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/datasources/api_content_source.dart';
import '../../domain/content_page.dart';

/// A page the admin writes, read from the server by its slug.
///
/// Three states and no fourth: loading, an error he can retry, and the page.
/// Nothing here carries the app's own words, so an unpublished page is empty
/// rather than filled with a copy that lives in the binary.
class ContentPageHost extends StatefulWidget {
  const ContentPageHost(
      {super.key, required this.slug, this.source, this.header});

  final String slug;
  final ApiContentSource? source;

  /// An affordance the page cannot carry in text, such as the way into the
  /// chat with his coach.
  final Widget Function(BuildContext context)? header;

  @override
  State<ContentPageHost> createState() => _ContentPageHostState();
}

class _ContentPageHostState extends State<ContentPageHost> {
  ContentPage? _page;
  bool _busy = true;
  bool _failed = false;
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final source = widget.source;
    setState(() {
      _busy = true;
      _failed = false;
      _missing = false;
    });
    try {
      final page = source == null ? null : await source.bySlug(widget.slug);
      if (!mounted) return;
      setState(() {
        _page = page;
        _missing = page == null;
        _busy = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        // A page the admin has not published is not a fault: it is empty.
        _missing = e.code == 'not_found';
        _failed = !_missing;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  /// The page's own type: the display face for headings, the body face for
  /// paragraphs, the red for a link, and enough room between blocks that a list
  /// reads as a list.
  MarkdownStyleSheet _style(BuildContext context, bool arabic) =>
      MarkdownStyleSheet(
        h2: AppTypography.screenTitleFor(Directionality.of(context))
            .copyWith(fontSize: 20, height: 1.2, color: Colors.white),
        h3: AppTypography.label.copyWith(fontSize: 15, color: Colors.white),
        p: AppTypography.subtitle.copyWith(fontSize: 13.5, height: 1.7),
        strong:
            AppTypography.label.copyWith(fontSize: 13.5, color: Colors.white),
        listBullet:
            AppTypography.subtitle.copyWith(fontSize: 13.5, height: 1.7),
        blockSpacing: 14,
        h2Padding: const EdgeInsets.only(top: 18, bottom: 6),
        h3Padding: const EdgeInsets.only(top: 12, bottom: 4),
        listIndent: 18,
        a: AppTypography.label.copyWith(
            fontSize: 13.5,
            color: AppColors.red,
            decoration: TextDecoration.underline),
        textAlign: arabic ? WrapAlignment.end : WrapAlignment.start,
        textScaler: MediaQuery.textScalerOf(context),
      );

  Future<void> _open(BuildContext context, String href) async {
    final uri = Uri.tryParse(href);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final page = _page;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 0),
              child: Row(
                children: [
                  const BackChevron(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ScriptText(page?.title(arabic) ?? '',
                        style: AppTypography.screenTitle
                            .copyWith(fontSize: 24, height: 1)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: _body(context, t, arabic, page)),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations t, bool arabic,
      ContentPage? page) {
    if (_busy) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_failed) {
      return LoadErrorState(
        title: t.loadErrorTitle,
        message: t.loadErrorBody,
        retryLabel: t.retry,
        onRetry: _load,
      );
    }
    if (_missing || page == null || page.body(arabic).trim().isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(t.contentNotPublished,
              textAlign: TextAlign.center,
              style:
                  AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
        ),
      );
    }
    final markdown = page.body(arabic);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      children: [
        if (widget.header != null) ...[
          widget.header!(context),
          const SizedBox(height: 18),
        ],
        // The app's own type, colours and rhythm, not the package's defaults:
        // a page the admin wrote still has to look like the rest of the app.
        MarkdownBody(
          data: markdown,
          selectable: true,
          styleSheet: _style(context, arabic),
          onTapLink: (text, href, title) {
            if (href == null || href.isEmpty) return;
            // A link leaves the app; it never opens inside it.
            unawaited(_open(context, href));
          },
        ),
      ],
    );
  }
}
