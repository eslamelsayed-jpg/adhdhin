import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/tokens.dart';
import '../../widgets/primitives.dart';

/// About screen, rebuilt from the locked mockup (design/about-mihrab-glow.png).
///
/// Every number in [_M] was measured on the 1080x2072 mockup and divided by 3
/// to reach logical dp, so this file is the mockup in code. If the design ever
/// changes, change [_M] and nothing else.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: T.background),
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _TopBar(),
                    const _MihrabPanel(),
                    const SizedBox(height: _M.panelToFollow),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: T.pagePadding),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          'تابعنا',
                          style: TextStyle(
                            fontFamily: T.arabic,
                            fontSize: _M.followSize,
                            fontWeight: FontWeight.w500,
                            color: T.goldDim,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: _M.followToRule),
                    const Hairline(color: T.dividerFull),
                    const SizedBox(height: _M.ruleToCards),
                    const _LinkCard(
                      label: 'فيسبوك',
                      handle: 'eslam.elsayed.570',
                      icon: FontAwesomeIcons.facebookF,
                      url: 'https://www.facebook.com/eslam.elsayed.570',
                    ),
                    const SizedBox(height: _M.cardGap),
                    const _LinkCard(
                      label: 'إنستجرام',
                      handle: 'eslam._elsayed',
                      icon: FontAwesomeIcons.instagram,
                      url: 'https://www.instagram.com/eslam._elsayed',
                    ),
                    const SizedBox(height: _M.cardGap),
                    const _LinkCard(
                      label: 'لينكدإن',
                      handle: 'eslam-elsayed',
                      icon: FontAwesomeIcons.linkedinIn,
                      url: 'https://www.linkedin.com/in/eslam-elsayed-249b7935b',
                    ),
                    const Spacer(),
                    const SizedBox(height: _M.cardsToRule),
                    Center(
                      child: Hairline(width: _M.shortRule, color: T.dividerShort),
                    ),
                    const SizedBox(height: _M.ruleToSignature),
                    const Center(
                      child: Text(
                        'صنع بواسطة إسلام السيد',
                        style: TextStyle(
                          fontFamily: T.nastaliq,
                          fontSize: _M.signatureSize,
                          color: T.gold,
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: _M.signatureToYear),
                    const Center(
                      child: Text(
                        '1448 H · 2026',
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: _M.yearSize,
                          fontWeight: FontWeight.w400,
                          color: T.textMuted,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: _M.bottomInset),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Measured metrics (dp). Source: design/about-mihrab-glow.png at 1080x2072.
class _M {
  _M._();

  static const double barHeight = 78;
  static const double titleSize = 18;
  static const double chevronWidth = 12;
  static const double chevronHeight = 22.7;
  static const double chevronStroke = 1.6;
  static const double chevronInset = 24;

  static const double panelWidth = 274;
  static const double panelHeight = 306.7;
  static const double panelBorder = 0.7;

  static const double iconRingSize = 81;
  static const double iconRingStroke = 0.7;
  static const double iconInset = 3;
  static const double panelTopToIcon = 20.8;

  static const double nameSize = 56;
  static const double iconToName = 4;

  static const double latinNameSize = 9;
  static const double latinNameSpacing = 2.6;
  static const double nameToLatin = 4;

  static const double latinToRule = 12;
  static const double nameRule = 40;
  static const double ruleToTagline = 8;

  static const double taglineSize = 19.5;
  static const double taglineToEnglish = 4;
  static const double englishSize = 10;
  static const double englishToVersion = 6;
  static const double versionSize = 10;

  static const double panelToFollow = 15;
  static const double followSize = 11.5;
  static const double followToRule = 10;
  static const double ruleToCards = 17;

  static const double cardHeight = 45.4;
  static const double cardRadius = 8;
  static const double cardGap = 5.3;
  static const double cardEdge = 8;
  static const double tileSize = 26.7;
  static const double tileRadius = 8;
  static const double tileGlyph = 15;
  static const double tileToText = 11.7;
  static const double labelSize = 15.5;
  static const double handleSize = 10;
  static const double chevronCardWidth = 4.7;
  static const double chevronCardHeight = 8;
  static const double chevronCardStroke = 1.67;
  static const double chevronCardInset = 10.3;

  static const double cardsToRule = 18;
  static const double shortRule = 40;
  static const double ruleToSignature = 4;
  static const double signatureSize = 26;
  static const double signatureToYear = 4;
  static const double yearSize = 11;
  static const double bottomInset = 11.7;
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _M.barHeight,
      child: Stack(
        children: [
          const Center(
            child: Text(
              'عن التطبيق',
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: _M.titleSize,
                fontWeight: FontWeight.w500,
                color: T.textPrimary,
                height: 1.2,
              ),
            ),
          ),
          PositionedDirectional(
            end: _M.chevronInset,
            top: 0,
            bottom: 0,
            child: GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Chevron(
                    width: _M.chevronWidth,
                    height: _M.chevronHeight,
                    stroke: _M.chevronStroke,
                    color: T.textPrimary,
                    pointsLeft: false,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The mihrab: an arched panel with a soft glow behind the app icon.
class _MihrabPanel extends StatelessWidget {
  const _MihrabPanel();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: _M.panelWidth,
        height: _M.panelHeight,
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _PanelPainter())),
            Padding(
              padding: const EdgeInsets.only(top: _M.panelTopToIcon),
              child: Column(
                children: [
                  Container(
                    width: _M.iconRingSize,
                    height: _M.iconRingSize,
                    padding: const EdgeInsets.all(_M.iconInset),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: T.iconRing,
                        width: _M.iconRingStroke,
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/branding/app_icon.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: _M.iconToName),
                  const Text(
                    'أذِّن',
                    style: TextStyle(
                      fontFamily: T.nastaliq,
                      fontSize: _M.nameSize,
                      color: T.gold,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: _M.nameToLatin),
                  const Text(
                    'A D H D H I N',
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: _M.latinNameSize,
                      fontWeight: FontWeight.w400,
                      letterSpacing: _M.latinNameSpacing,
                      color: T.goldDim,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: _M.latinToRule),
                  const Hairline(width: _M.nameRule, color: T.dividerName),
                  const SizedBox(height: _M.ruleToTagline),
                  const Text(
                    'أذانٌ في وقته',
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: _M.taglineSize,
                      fontWeight: FontWeight.w400,
                      color: T.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: _M.taglineToEnglish),
                  const Text(
                    'Every prayer, called on time',
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: _M.englishSize,
                      fontWeight: FontWeight.w400,
                      color: T.textMuted,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: _M.englishToVersion),
                  const Text(
                    'الإصدار 1.0.0',
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: _M.versionSize,
                      fontWeight: FontWeight.w400,
                      color: T.textMuted,
                      height: 1.2,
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
}

class _PanelPainter extends CustomPainter {
  const _PanelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2;
    final arch = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, radius)
      ..arcToPoint(Offset(size.width, radius),
          radius: Radius.circular(radius), clockwise: true)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.save();
    canvas.clipPath(arch);
    canvas.drawPath(arch, Paint()..color = T.surface);
    // soft glow behind the icon, warm and low so the icon keeps its colour
    final glow = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.6),
        radius: 0.98,
        colors: [
          Color(0x4DD9B66A),
          Color(0x22D9B66A),
          Color(0x09D9B66A),
          Color(0x00D9B66A),
        ],
        stops: [0.0, 0.3, 0.62, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glow);
    canvas.restore();

    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _M.panelBorder
        ..color = T.archBorder,
    );
  }

  @override
  bool shouldRepaint(_PanelPainter oldDelegate) => false;
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.label,
    required this.handle,
    required this.icon,
    required this.url,
  });

  final String label;
  final String handle;
  final FaIconData icon;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: T.pagePadding),
      child: GestureDetector(
        onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: _M.cardHeight,
          decoration: BoxDecoration(
            color: T.surface,
            borderRadius: BorderRadius.circular(_M.cardRadius),
          ),
          child: Row(
            children: [
              const SizedBox(width: _M.cardEdge),
              Container(
                width: _M.tileSize,
                height: _M.tileSize,
                decoration: BoxDecoration(
                  color: T.tile,
                  borderRadius: BorderRadius.circular(_M.tileRadius),
                ),
                child: Center(
                  child: FaIcon(icon, size: _M.tileGlyph, color: T.gold),
                ),
              ),
              const SizedBox(width: _M.tileToText),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontFamily: T.arabic,
                        fontSize: _M.labelSize,
                        fontWeight: FontWeight.w700,
                        color: T.textPrimary,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      handle,
                      style: const TextStyle(
                        fontFamily: T.arabic,
                        fontSize: _M.handleSize,
                        fontWeight: FontWeight.w400,
                        color: T.gold,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const Chevron(
                width: _M.chevronCardWidth,
                height: _M.chevronCardHeight,
                stroke: _M.chevronCardStroke,
                color: T.chevronMuted,
              ),
              const SizedBox(width: _M.chevronCardInset),
            ],
          ),
        ),
      ),
    );
  }
}
