import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import 'geo_modal.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Onboarding : présente le Juna, l'offre principale de Juna Eats.
// Même message que discover.junaeats.com. Toutes les illustrations sont
// dessinées ici ou incluses dans l'app : rien n'est téléchargé.
// ─────────────────────────────────────────────────────────────────────────────

const _kOrangeSoft = Color(0xFFFF8A5C);
const _kMint = Color(0xFFD9ECD6);
const _kMintDim = Color(0xFFA9CCA6);

const _plat1 = 'assets/images/onboarding-plat-1.webp';
const _plat2 = 'assets/images/onboarding-plat-2.webp';
const _plat3 = 'assets/images/onboarding-plat-3.webp';

TextStyle _font({
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color color = Colors.white,
  double? height,
  double? spacing,
}) =>
    TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

class _Slide {
  final String eyebrow;
  final String title;
  final String accent;
  final String sub;
  const _Slide({required this.eyebrow, required this.title, required this.accent, required this.sub});
}

const _slides = [
  _Slide(
    eyebrow: '#LePassMultiResto',
    title: 'Un pass, plusieurs restos, ',
    accent: 'les plats que vous voulez.',
    sub: 'Le Juna, c’est le pass repas de Juna Eats, valable chez plusieurs restaurants de votre ville.',
  ),
  _Slide(
    eyebrow: 'Payé une fois',
    title: 'Vous payez ',
    accent: 'une seule fois.',
    sub: 'En Mobile Money, au moment d’acheter votre Juna. Ensuite, chaque commande est simplement déduite de votre pass.',
  ),
  _Slide(
    eyebrow: 'Plusieurs restaurants',
    title: 'Chaque jour, ',
    accent: 'le plat de votre choix.',
    sub: 'Le même plat ou un autre à chaque fois, chez le restaurant que vous voulez, parmi tous ceux de votre pass.',
  ),
  _Slide(
    eyebrow: 'Aucun jour imposé',
    title: 'Vous mangez ',
    accent: 'quand vous voulez.',
    sub: 'Sautez autant de jours que vous voulez. Plats restants et date de fin restent toujours sous vos yeux.',
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  double _page = 0;

  late final AnimationController _intro;
  late final AnimationController _float;

  // Écran 1 : hashtag tapé lettre par lettre
  int _typed = 0;
  Timer? _typeTimer;

  bool _reduceMotion = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _float = AnimationController(vsync: this, duration: const Duration(seconds: 6));
    _pageController.addListener(() {
      if (_pageController.hasClients) setState(() => _page = _pageController.page ?? 0);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    if (_reduceMotion) {
      _intro.value = 1;
      _typed = _slides[0].eyebrow.length;
    } else {
      _intro.forward();
      _float.repeat();
      _startTyping();
    }
  }

  void _startTyping() {
    _typeTimer?.cancel();
    _typed = 0;
    _typeTimer = Timer(const Duration(milliseconds: 650), () {
      _typeTimer = Timer.periodic(const Duration(milliseconds: 80), (t) {
        if (!mounted) return t.cancel();
        setState(() => _typed++);
        if (_typed >= _slides[0].eyebrow.length) t.cancel();
      });
    });
  }

  @override
  void dispose() {
    _typeTimer?.cancel();
    _pageController.dispose();
    _intro.dispose();
    _float.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
  }

  Future<void> _next() async {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    } else {
      await _finish();
    }
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);
    if (mounted) _showGeoModal();
  }

  void _showGeoModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const GeoModal(),
    ).then((_) {
      if (mounted) context.go(AppRoutes.home);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentIndex == _slides.length - 1;
    final compact = MediaQuery.of(context).size.height < 700;

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _Background(page: _page),
          SafeArea(
            child: FadeTransition(
              opacity: CurvedAnimation(parent: _intro, curve: Curves.easeOut),
              child: Column(
                children: [
                  // ── Haut : logo + passer ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                          child: Image.asset('assets/images/juna-icon.png', fit: BoxFit.contain),
                        ),
                        const SizedBox(width: 10),
                        Text('Juna Eats', style: _font(size: 16, weight: FontWeight.w700)),
                        const Spacer(),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 250),
                          opacity: isLast ? 0 : 1,
                          child: TextButton(
                            onPressed: isLast ? null : _finish,
                            child: Text('Passer', style: _font(size: 14, weight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.6))),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Pages ──
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      onPageChanged: _onPageChanged,
                      itemCount: _slides.length,
                      itemBuilder: (_, i) {
                        final delta = (_page - i).clamp(-1.0, 1.0);
                        final fade = (1 - delta.abs() * 1.4).clamp(0.0, 1.0);
                        return Column(
                          children: [
                            // Illustration : légère parallaxe
                            Expanded(
                              child: Transform.translate(
                                offset: Offset(delta * 70, 0),
                                child: Opacity(
                                  opacity: fade,
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                                    child: FittedBox(
                                      fit: BoxFit.contain,
                                      child: SizedBox(width: 340, height: 420, child: _visualFor(i)),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Texte
                            Transform.translate(
                              offset: Offset(delta * 30, 0),
                              child: Opacity(
                                opacity: fade,
                                child: _SlideText(
                                  slide: _slides[i],
                                  typed: i == 0 ? _typed : null,
                                  compact: compact,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  // ── Bas : indicateurs + bouton ──
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, compact ? 14 : 22, 24, compact ? 14 : 20),
                    child: Row(
                      children: [
                        Row(
                          children: List.generate(_slides.length, (i) {
                            final active = i == _currentIndex;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                              margin: const EdgeInsets.only(right: 6),
                              width: active ? 26 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: active ? _kOrangeSoft : Colors.white.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          }),
                        ),
                        const Spacer(),
                        _PrimaryButton(label: isLast ? 'Commencer' : 'Suivant', onTap: _next, wide: isLast),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _visualFor(int i) {
    final active = i == _currentIndex;
    switch (i) {
      case 0:
        return _PassVisual(float: _float);
      case 1:
        return _PaymentVisual(float: _float, active: active);
      case 2:
        return _ChoiceVisual(float: _float, active: active, reduceMotion: _reduceMotion);
      default:
        return _CalendarVisual(float: _float, active: active);
    }
  }
}

// ── Texte d'un écran ─────────────────────────────────────────────────────────

class _SlideText extends StatelessWidget {
  final _Slide slide;
  final int? typed; // non nul : effet machine à écrire
  final bool compact;
  const _SlideText({required this.slide, required this.typed, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (typed != null)
            _Typewriter(text: slide.eyebrow, count: typed!)
          else
            Row(
              children: [
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text(slide.eyebrow.toUpperCase(), style: _font(size: 11, weight: FontWeight.w800, color: _kMint, spacing: 1.8)),
              ],
            ),
          SizedBox(height: compact ? 10 : 14),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: slide.title),
              TextSpan(text: slide.accent, style: const TextStyle(color: _kOrangeSoft)),
            ]),
            style: _font(size: compact ? 28 : 33, weight: FontWeight.w800, height: 1.1, spacing: -0.8),
          ),
          SizedBox(height: compact ? 10 : 14),
          Text(
            slide.sub,
            style: _font(size: compact ? 14 : 15.5, weight: FontWeight.w400, color: Colors.white.withValues(alpha: 0.75), height: 1.55),
          ),
        ],
      ),
    );
  }
}

class _Typewriter extends StatelessWidget {
  final String text;
  final int count;
  const _Typewriter({required this.text, required this.count});

  @override
  Widget build(BuildContext context) {
    final shown = text.substring(0, count.clamp(0, text.length));
    final style = _font(size: 17, weight: FontWeight.w800, color: _kMint, spacing: -0.2);
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Stack(
          children: [
            // Réserve la place du texte complet : pas de saut de mise en page
            Opacity(opacity: 0, child: Text('$text ', style: style)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: shown.isEmpty ? '' : shown.substring(0, 1), style: const TextStyle(color: _kOrangeSoft)),
                    TextSpan(text: shown.length > 1 ? shown.substring(1) : ''),
                  ]),
                  style: style,
                ),
                const _Caret(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Caret extends StatefulWidget {
  const _Caret();
  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Opacity(
        opacity: _c.value < 0.5 ? 1 : 0,
        child: Container(margin: const EdgeInsets.only(left: 2), width: 2, height: 19, color: _kOrangeSoft),
      ),
    );
  }
}

// ── Bouton ───────────────────────────────────────────────────────────────────

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool wide;
  const _PrimaryButton({required this.label, required this.onTap, required this.wide});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            height: 56,
            padding: EdgeInsets.symmetric(horizontal: wide ? 30 : 24),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: _font(size: 16, weight: FontWeight.w800, color: AppColors.primary)),
                const SizedBox(width: 10),
                const Icon(Icons.arrow_forward_rounded, color: AppColors.primary, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Fond ─────────────────────────────────────────────────────────────────────

class _Background extends StatelessWidget {
  final double page;
  const _Background({required this.page});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.7, -1.0),
              radius: 1.5,
              colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
              stops: [0.0, 0.4, 0.85],
            ),
          ),
        ),
        // Halo orange qui glisse avec les pages
        Positioned(
          top: -160,
          right: -180 + page * (w * 0.22),
          child: Container(
            width: 440,
            height: 440,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [AppColors.accent.withValues(alpha: 0.34), AppColors.accent.withValues(alpha: 0)]),
            ),
          ),
        ),
        const CustomPaint(painter: _StripesPainter(opacity: 0.025, gap: 14)),
      ],
    );
  }
}

class _StripesPainter extends CustomPainter {
  final double opacity;
  final double gap;
  const _StripesPainter({required this.opacity, required this.gap});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..strokeWidth = 2;
    for (double x = -size.height; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StripesPainter old) => old.opacity != opacity || old.gap != gap;
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  const _DashedLinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + 4, size.width), 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter old) => old.color != color;
}

// ── Petites briques visuelles ────────────────────────────────────────────────

/// Fait flotter son enfant doucement, avec un décalage de phase.
class _Floating extends StatelessWidget {
  final Animation<double> float;
  final double phase;
  final double amplitude;
  final Widget child;
  const _Floating({required this.float, required this.child, this.phase = 0, this.amplitude = 7});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: float,
      child: child,
      builder: (_, c) => Transform.translate(
        offset: Offset(0, math.sin((float.value + phase) * 2 * math.pi) * amplitude),
        child: c,
      ),
    );
  }
}

class _Plate extends StatelessWidget {
  final String asset;
  final double size;
  final String? label;
  const _Plate({required this.asset, required this.size, this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size + (label != null ? 12 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))],
            ),
            child: ClipOval(child: Image.asset(asset, fit: BoxFit.cover)),
          ),
          if (label != null)
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: Text(label!, style: _font(size: 10, weight: FontWeight.w800, color: AppColors.primary)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconBg;
  final Color iconColor;
  const _Toast({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconBg = AppColors.primarySurface,
    this.iconColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _font(size: 12, weight: FontWeight.w800, color: AppColors.textPrimary)),
              const SizedBox(height: 1),
              Text(subtitle, style: _font(size: 10.5, weight: FontWeight.w500, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

/// La carte du pass, comme sur le site.
class _PassCard extends StatelessWidget {
  static const double width = 262;
  const _PassCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 40, offset: const Offset(0, 20))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-1, -1),
                    radius: 1.6,
                    colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
                    stops: [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
            const Positioned.fill(child: CustomPaint(painter: _StripesPainter(opacity: 0.04, gap: 10))),
            Positioned(
              right: -60,
              top: -70,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [AppColors.accent.withValues(alpha: 0.55), AppColors.accent.withValues(alpha: 0)]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                        child: Image.asset('assets/images/juna-icon.png', fit: BoxFit.contain),
                      ),
                      const SizedBox(width: 10),
                      Text('PASS LE JUNA', style: _font(size: 11, weight: FontWeight.w800, color: AppColors.primarySurface, spacing: 1.4)),
                      const Spacer(),
                      Container(
                        width: 30,
                        height: 22,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: const LinearGradient(colors: [Color(0xFFF7C9A9), Color(0xFFE99B6B)]),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('6', style: _font(size: 66, weight: FontWeight.w800, height: 0.95, spacing: -2)),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text('plats à choisir\nparmi 30', style: _font(size: 13, color: _kMint, height: 1.2)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (var i = 0; i < 6; i++)
                        Container(
                          margin: const EdgeInsets.only(right: 5),
                          width: 19,
                          height: 7,
                          decoration: BoxDecoration(
                            color: i < 2 ? Colors.white.withValues(alpha: 0.25) : Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      const Spacer(),
                      Text('4 restants', style: _font(size: 11.5, weight: FontWeight.w700, color: _kMint)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  CustomPaint(size: const Size(double.infinity, 1), painter: _DashedLinePainter(Colors.white.withValues(alpha: 0.35))),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _cardStat('VALABLE', '30 jours'),
                      _cardStat('RESTAURANTS', 'Plusieurs'),
                      _cardStat('PAYÉ UNE FOIS', '6 000 F'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardStat(String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: _font(size: 8.5, weight: FontWeight.w600, color: _kMintDim, spacing: 0.4)),
            const SizedBox(height: 3),
            Text(value, style: _font(size: 13, weight: FontWeight.w700)),
          ],
        ),
      );
}

class _Rings extends StatelessWidget {
  const _Rings();
  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 330,
          height: 330,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.09))),
        ),
        Container(
          width: 240,
          height: 240,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.04)),
        ),
      ],
    );
  }
}

// ── Écran 1 : le pass et ses plats ───────────────────────────────────────────

class _PassVisual extends StatelessWidget {
  final Animation<double> float;
  const _PassVisual({required this.float});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(child: Center(child: _Rings())),
        Positioned(
          left: 39,
          top: 92,
          child: _Floating(
            float: float,
            phase: 0.5,
            amplitude: 4,
            child: Transform.rotate(angle: -4 * math.pi / 180, child: const _PassCard()),
          ),
        ),
        Positioned(left: -6, top: 0, child: _Floating(float: float, child: const _Plate(asset: _plat2, size: 96, label: 'Poulet braisé'))),
        Positioned(right: -6, top: 30, child: _Floating(float: float, phase: 0.33, child: const _Plate(asset: _plat1, size: 82, label: 'Pâte & sauce'))),
        Positioned(right: -8, bottom: -14, child: _Floating(float: float, phase: 0.66, child: const _Plate(asset: _plat3, size: 88, label: 'Sauce feuilles'))),
        Positioned(
          left: 0,
          bottom: 4,
          child: _Floating(
            float: float,
            phase: 0.2,
            amplitude: 5,
            child: const _Toast(icon: Icons.check_rounded, title: 'Plat reçu', subtitle: 'Il vous en reste 4'),
          ),
        ),
      ],
    );
  }
}

// ── Écran 2 : un seul paiement ───────────────────────────────────────────────

class _PaymentVisual extends StatelessWidget {
  final Animation<double> float;
  final bool active;
  const _PaymentVisual({required this.float, required this.active});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(child: Center(child: _Rings())),
        // Le pass, en arrière-plan
        Positioned(
          right: -24,
          top: 4,
          child: Transform.rotate(
            angle: 9 * math.pi / 180,
            child: Opacity(opacity: 0.9, child: Transform.scale(scale: 0.72, child: const _PassCard())),
          ),
        ),
        // Reçu de paiement
        Positioned(
          left: 22,
          top: 60,
          child: _Floating(
            float: float,
            phase: 0.4,
            amplitude: 4,
            child: Container(
              width: 256,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 40, offset: const Offset(0, 20))],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: const BoxDecoration(color: AppColors.primarySurface, shape: BoxShape.circle),
                        child: const Icon(Icons.phone_android_rounded, size: 16, color: AppColors.primary),
                      ),
                      const SizedBox(width: 8),
                      Text('Mobile Money', style: _font(size: 12.5, weight: FontWeight.w700, color: AppColors.textPrimary)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.primarySurface, borderRadius: BorderRadius.circular(99)),
                        child: Text('Payé', style: _font(size: 10.5, weight: FontWeight.w800, color: AppColors.primary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TweenAnimationBuilder<double>(
                    key: ValueKey(active),
                    tween: Tween(begin: active ? 0 : 1, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (_, v, child) => Transform.scale(scale: v, child: child),
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
                      ),
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 36),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('6 000 F', style: _font(size: 34, weight: FontWeight.w800, color: AppColors.textPrimary, spacing: -1)),
                  const SizedBox(height: 2),
                  Text('Pass Le Juna · 6 plats · 30 jours', style: _font(size: 11.5, color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  const CustomPaint(size: Size(double.infinity, 1), painter: _DashedLinePainter(AppColors.border)),
                  const SizedBox(height: 14),
                  Text.rich(
                    TextSpan(children: [
                      const TextSpan(text: 'Ensuite, chaque commande est '),
                      TextSpan(text: 'déduite du pass', style: _font(size: 11.5, weight: FontWeight.w800, color: AppColors.primary)),
                    ]),
                    textAlign: TextAlign.center,
                    style: _font(size: 11.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Rassurance, sans nom d'opérateur : valable dans tous les pays
        Positioned(
          left: 0,
          bottom: 8,
          child: _Floating(
            float: float,
            phase: 0.15,
            amplitude: 5,
            child: const _Toast(icon: Icons.lock_outline_rounded, title: 'Paiement sécurisé', subtitle: 'Par Mobile Money, en une fois'),
          ),
        ),
      ],
    );
  }
}

// ── Écran 3 : le choix du plat ───────────────────────────────────────────────
// Une liste qui défile lentement dans la carte « Votre Juna » : on sent qu'il y
// a beaucoup de plats. Le « Choisi » saute d'un plat à l'autre, sans suivre
// l'ordre de la liste : on prend celui qu'on veut, quand on veut.

class _ChoiceVisual extends StatefulWidget {
  final Animation<double> float;
  final bool active;
  final bool reduceMotion;
  const _ChoiceVisual({required this.float, required this.active, required this.reduceMotion});

  @override
  State<_ChoiceVisual> createState() => _ChoiceVisualState();
}

class _ChoiceVisualState extends State<_ChoiceVisual> with SingleTickerProviderStateMixin {
  static const _dishes = [
    ('assets/images/onboarding-plat-2.webp', 'Poulet braisé', 'Chez Awa'),
    ('assets/images/onboarding-plat-1.webp', 'Pâte & sauce', 'Maquis du Carrefour'),
    ('assets/images/onboarding-riz-au-gras.webp', 'Riz au gras', 'Saveurs du Quartier'),
    ('assets/images/onboarding-plat-3.webp', 'Sauce feuilles', 'La Table de Rose'),
    ('assets/images/onboarding-attieke-poulet.webp', 'Attiéké & poulet', 'Chez Awa'),
    ('assets/images/onboarding-kedjenou.webp', 'Kedjenou', 'Maquis du Carrefour'),
  ];

  static const double _rowHeight = 62;
  static const double _gap = 8;
  static const double _pitch = _rowHeight + _gap;
  static const double _viewport = 222; // un peu plus de 3 plats visibles
  static const double _speed = 18; // pixels par seconde : lent, on suit des yeux
  static const double _loop = _pitch * 6;

  // Où tombe le prochain choix dans la fenêtre (0 = haut, 1 = bas) :
  // jamais dans l'ordre de la liste.
  static const _picks = [0.52, 0.12, 0.86, 0.34, 0.70, 0.18];

  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _offset = 0;
  double _sinceChoice = 0;
  int _pickIndex = 0;
  int _selected = 1;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _sync();
  }

  @override
  void didUpdateWidget(covariant _ChoiceVisual old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _sync();
  }

  void _sync() {
    final shouldRun = widget.active && !widget.reduceMotion;
    if (shouldRun && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0 || dt > 0.25) return;
    setState(() {
      _offset = (_offset + _speed * dt) % _loop;
      _sinceChoice += dt;
      if (_sinceChoice >= 2.4) {
        _sinceChoice = 0;
        _choose();
      }
    });
  }

  void _choose() {
    // Plat visible à la hauteur visée ; on évite de reprendre le même ou le suivant
    for (var tries = 0; tries < _picks.length; tries++) {
      final y = _offset + _picks[_pickIndex] * _viewport;
      _pickIndex = (_pickIndex + 1) % _picks.length;
      final candidate = (y ~/ _pitch) % _dishes.length;
      final next = (_selected + 1) % _dishes.length;
      if (candidate != _selected && candidate != next) {
        _selected = candidate;
        return;
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final float = widget.float;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(child: Center(child: _Rings())),
        Positioned(
          left: 16,
          right: 16,
          top: 50,
          child: _Floating(
            float: float,
            phase: 0.3,
            amplitude: 3,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 12, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 40, offset: const Offset(0, 20))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, right: 4),
                    child: Row(
                      children: [
                        Text('Votre Juna', style: _font(size: 15, weight: FontWeight.w800, color: AppColors.textPrimary)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.primarySurface, borderRadius: BorderRadius.circular(99)),
                          child: Text('30 plats inclus', style: _font(size: 11, weight: FontWeight.w800, color: AppColors.primary)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text('Prenez celui que vous voulez, dans l’ordre que vous voulez.', style: _font(size: 11, color: AppColors.textSecondary)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _scrollingList()),
                      const SizedBox(width: 6),
                      _scrollbar(),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 8,
          child: _Floating(float: float, phase: 0.1, child: _chip(Icons.delivery_dining_rounded, 'Livraison ou retrait')),
        ),
        Positioned(
          left: 0,
          bottom: 6,
          child: _Floating(
            float: float,
            phase: 0.7,
            amplitude: 5,
            child: const _Toast(
              icon: Icons.storefront_rounded,
              title: 'Demain, un autre resto ?',
              subtitle: 'C’est vous qui voyez',
              iconBg: Color(0xFFFDE7DE),
              iconColor: Color(0xFFB8380F),
            ),
          ),
        ),
      ],
    );
  }

  Widget _scrollingList() {
    // La liste est doublée pour boucler sans à-coup
    final rows = <Widget>[
      for (var i = 0; i < _dishes.length * 2; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: _gap),
          child: _dishRow(_dishes[i % _dishes.length], i % _dishes.length == _selected),
        ),
    ];
    return SizedBox(
      height: _viewport,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
          stops: [0.0, 0.1, 0.84, 1.0],
        ).createShader(rect),
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: double.infinity,
            child: Transform.translate(
              offset: Offset(0, -_offset),
              child: Column(mainAxisSize: MainAxisSize.min, children: rows),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scrollbar() {
    const track = _viewport - 20;
    const thumb = 44.0;
    final top = (_offset / _loop) * (track - thumb);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        width: 4,
        height: track,
        decoration: BoxDecoration(color: AppColors.surfaceGrey, borderRadius: BorderRadius.circular(4)),
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: top),
          child: Container(
            width: 4,
            height: thumb,
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(4)),
          ),
        ),
      ),
    );
  }

  Widget _dishRow((String, String, String) dish, bool selected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOut,
      height: _rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.primarySurface : const Color(0xFFF8F8F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 2),
      ),
      child: Row(
        children: [
          AnimatedScale(
            scale: selected ? 1.08 : 1,
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: ClipOval(child: Image.asset(dish.$1, fit: BoxFit.cover)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dish.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: _font(size: 13, weight: FontWeight.w700, color: AppColors.textPrimary)),
                Text(dish.$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: _font(size: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: FadeTransition(opacity: anim, child: child)),
            child: selected
                ? Container(
                    key: const ValueKey('on'),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(99)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_rounded, size: 13, color: Colors.white),
                        const SizedBox(width: 3),
                        Text('Choisi', style: _font(size: 11, weight: FontWeight.w800)),
                      ],
                    ),
                  )
                : Padding(
                    key: const ValueKey('off'),
                    padding: const EdgeInsets.only(right: 6),
                    child: Text('Inclus', style: _font(size: 11, weight: FontWeight.w700, color: AppColors.textLight)),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(99),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(label, style: _font(size: 11.5, weight: FontWeight.w700, color: AppColors.textPrimary)),
          ],
        ),
      );
}

// ── Écran 4 : les jours libres ───────────────────────────────────────────────

class _CalendarVisual extends StatelessWidget {
  final Animation<double> float;
  final bool active;
  const _CalendarVisual({required this.float, required this.active});

  static const _eaten = {1: _plat2, 6: _plat1};
  static const _today = 9;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(child: Center(child: _Rings())),
        Positioned(
          left: 20,
          right: 20,
          top: 40,
          child: _Floating(
            float: float,
            phase: 0.25,
            amplitude: 4,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 40, offset: const Offset(0, 20))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Mon Juna', style: _font(size: 15, weight: FontWeight.w800, color: AppColors.textPrimary)),
                      const Spacer(),
                      Text('Encore 21 jours', style: _font(size: 11.5, weight: FontWeight.w700, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('4', style: _font(size: 30, weight: FontWeight.w800, color: AppColors.primary, height: 1)),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text('plats restants sur 6', style: _font(size: 12, color: AppColors.textSecondary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(active),
                      tween: Tween(begin: active ? 0 : 1 / 3, end: 1 / 3),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => LinearProgressIndicator(
                        value: v,
                        minHeight: 7,
                        backgroundColor: AppColors.primarySurface,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 7,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    children: [for (var d = 0; d < 21; d++) _day(d)],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _legend(AppColors.primary, 'Plat commandé'),
                      const SizedBox(width: 14),
                      _legend(const Color(0xFFDADADA), 'Jour sauté'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 8,
          child: _Floating(
            float: float,
            phase: 0.6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(99),
                boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.4), blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: Text('Aucun jour imposé', style: _font(size: 12, weight: FontWeight.w800)),
            ),
          ),
        ),
        Positioned(
          left: 0,
          bottom: 0,
          child: _Floating(
            float: float,
            phase: 0.1,
            amplitude: 5,
            child: const _Toast(
              icon: Icons.replay_rounded,
              title: 'Restaurant indisponible ?',
              subtitle: 'Le plat revient sur votre pass',
            ),
          ),
        ),
      ],
    );
  }

  Widget _day(int d) {
    final dish = _eaten[d];
    final isToday = d == _today;
    final isPast = d < _today;
    final delay = d * 0.03;

    Widget cell;
    if (dish != null) {
      cell = Container(
        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.all(3),
        child: Container(
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: ClipOval(child: Image.asset(dish, fit: BoxFit.cover)),
        ),
      );
    } else {
      cell = Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPast ? const Color(0xFFEDEDED) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isToday ? AppColors.primary : (isPast ? Colors.transparent : AppColors.border),
            width: isToday ? 2 : 1,
          ),
        ),
        child: Text(
          '${d + 1}',
          style: _font(
            size: 11,
            weight: isToday ? FontWeight.w800 : FontWeight.w600,
            color: isToday ? AppColors.primary : (isPast ? AppColors.textLight : AppColors.textSecondary),
          ),
        ),
      );
    }

    return TweenAnimationBuilder<double>(
      key: ValueKey('$active-$d'),
      tween: Tween(begin: active ? 0 : 1, end: 1),
      duration: Duration(milliseconds: 380 + (delay * 1000).round()),
      curve: Interval(delay.clamp(0.0, 0.9), 1, curve: Curves.easeOutBack),
      builder: (_, v, child) => Opacity(opacity: v.clamp(0.0, 1.0), child: Transform.scale(scale: 0.6 + 0.4 * v, child: child)),
      child: cell,
    );
  }

  Widget _legend(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(label, style: _font(size: 10.5, color: AppColors.textSecondary)),
        ],
      );
}
