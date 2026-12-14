import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../domain/entities/coach.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';

/// Reference: "Ahmed Khaled" coach profile. Full bleed hero, name, rating,
/// three stat tiles, About, two plan cards, red Subscribe button.
class CoachProfileScreen extends StatefulWidget {
  const CoachProfileScreen({super.key, this.coach, this.name, this.photoUrl});

  /// The coach that was tapped. Null in a golden, which uses the reference
  /// content, and null if the route was opened without one.
  final Coach? coach;

  /// Kept for the golden, which names the reference coach.
  final String? name;

  /// His own photo. Only the reference coach falls back to bundled artwork.
  final String? photoUrl;

  String? get _photo => coach?.coverUrl ?? photoUrl;

  String get _name => coach?.displayName ?? name ?? 'Ahmed Khaled';

  String? get _headline => coach?.headline ?? coach?.specialty;

  @override
  State<CoachProfileScreen> createState() => _CoachProfileScreenState();
}

class _CoachProfileScreenState extends State<CoachProfileScreen> {
  int _plan = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 92),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 264,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (widget.coach != null && widget._photo == null)
                        ColoredBox(
                          color: AppColors.surfaceRaised,
                          child: Center(
                              child: UserAvatar(name: widget._name, size: 120)),
                        )
                      else if (widget._photo == null)
                        Image.asset(
                          'assets/images/hero_profile.jpg',
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        )
                      else
                        Image.network(
                          widget._photo!,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, __, ___) => Image.asset(
                            'assets/images/hero_profile.jpg',
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                          ),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.background,
                              Color(0xE6050505),
                              Color(0x99050505),
                              Color(0x00000000),
                              AppColors.background,
                            ],
                            stops: [0, 0.10, 0.20, 0.40, 1],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 15,
                        top: 47,
                        child: BackChevron(onTap: () => Navigator.of(context).maybePop()),
                      ),
                      const Positioned(
                        right: 28,
                        top: 47,
                        child: Icon(Icons.ios_share, size: 22, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScriptText(widget._name, style: AppTypography.title.copyWith(fontSize: 30, letterSpacing: -0.6, height: 1.0)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(widget._headline ??
                                  AppLocalizations.of(context).demoCoachHeadline,
                              style: AppTypography.subtitle
                                  .copyWith(fontSize: 13.5, color: Colors.white)),
                          const SizedBox(width: 7),
                          const Icon(Icons.star_rounded, size: 18, color: AppColors.gold),
                          const SizedBox(width: 4),
                          ScriptText(
                              (widget.coach?.rating ?? 4.9).toStringAsFixed(1),
                              style: AppTypography.label.copyWith(
                                  fontSize: 13.5, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 4),
                          ScriptText(
                              '(${widget.coach?.reviewsCount ?? 42})',
                              style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
                        ],
                      ),
                      const SizedBox(height: 23),
                      Row(
                        children: [
                          _statTile(
                              icon: Icons.calendar_today_outlined,
                              value: '${widget.coach?.yearsExperience ?? 5}+',
                              label: AppLocalizations.of(context).years),
                          const SizedBox(width: 10),
                          _statTile(
                              icon: Icons.people_alt_outlined,
                              value: '${widget.coach?.clientsCount ?? 4200}',
                              label: AppLocalizations.of(context).clients),
                          const SizedBox(width: 10),
                          _statTile(
                              icon: Icons.fitness_center,
                              value: widget.coach?.specialty ?? '5 / Week',
                              label: ''),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(AppLocalizations.of(context).about, style: AppTypography.sectionTitle.copyWith(fontSize: 20)),
                      const SizedBox(height: 2),
                      Text(
                        'Build muscle, burn fat and reach your fitness goals with personalized plans and expert guidance.',
                        style: AppTypography.bodyText.copyWith(fontSize: 13.5, height: 1.38),
                      ),
                      const SizedBox(height: 12),
                      Text(AppLocalizations.of(context).plans, style: AppTypography.sectionTitle.copyWith(fontSize: 20)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                              child: _planCard(index: 0,
                                  title: AppLocalizations.of(context).planMonthly,
                                  price: 'EGP 499')),
                          const SizedBox(width: 11),
                          Expanded(
                            child: _planCard(
                              index: 1,
                              title: AppLocalizations.of(context).planThreeMonths,
                              price: 'EGP 1,299',
                              footer: 'Best Value',
                              badge: 'Best Value',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 17,
            right: 17,
            bottom: 7,
            child: PrimaryButton(
              label: AppLocalizations.of(context)
                  .demoSubscribePrice('EGP 499'),
              height: 43,
              onPressed: () {},
            ),
          ),
        ],
      ),
    );
  }

  Widget _statTile({required IconData icon, required String value, required String label}) {
    return Container(
      width: 94,
      height: 81,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 21, color: Colors.white),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: AppTypography.stat),
            ),
          ),
          if (label.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(label, style: AppTypography.caption),
          ],
        ],
      ),
    );
  }

  Widget _planCard({
    required int index,
    required String title,
    required String price,
    String? footer,
    String? badge,
  }) {
    final bool selected = _plan == index;
    return GestureDetector(
      onTap: () => setState(() => _plan = index),
      child: Container(
        height: 94,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF150E0F) : const Color(0xFF131313),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.red : AppColors.hairlineStrong,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (badge != null)
              Positioned(
                top: -11,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    badge,
                    style: AppTypography.label.copyWith(fontSize: 10.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ScriptText(title, style: AppTypography.label.copyWith(fontSize: 13.5)),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(price, style: AppTypography.title.copyWith(fontSize: 22)),
                  ),
                  if (footer != null) ...[
                    const SizedBox(height: 2),
                    Text(footer, style: AppTypography.caption.copyWith(fontSize: 11.5)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
