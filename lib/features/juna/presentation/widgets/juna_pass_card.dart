import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/juna_purchase_entity.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Les grandes cartes vertes du Juna, partagées par l'accueil et « Mon Juna » :
// - JunaActivePassCard : un pass actif (plats restants, fin, Commander)
// - JunaDiscoverCard : présentation du Juna quand on n'a pas encore de pass
// ─────────────────────────────────────────────────────────────────────────────

const _kOrangeSoft = Color(0xFFFF8A5C);
const _kMint = Color(0xFFD9ECD6);

const _plates = [
  'assets/images/onboarding-plat-2.webp',
  'assets/images/onboarding-plat-1.webp',
  'assets/images/onboarding-plat-3.webp',
];

BoxDecoration _greenCard({double radius = 24}) => BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const RadialGradient(
        center: Alignment(-1, -1),
        radius: 1.6,
        colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
        stops: [0.0, 0.45, 1.0],
      ),
      // Ombre courte et douce : la carte est posée sur la page, elle ne flotte pas
      boxShadow: [
        BoxShadow(color: AppColors.primaryDark.withValues(alpha: 0.14), blurRadius: 12, offset: const Offset(0, 4)),
      ],
    );

class _CardTexture extends StatelessWidget {
  const _CardTexture();
  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _StripesPainter())),
          Positioned(
            right: -70,
            top: -80,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [AppColors.accent.withValues(alpha: 0.5), AppColors.accent.withValues(alpha: 0)]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StripesPainter extends CustomPainter {
  const _StripesPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 2;
    for (double x = -size.height; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WhiteButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final IconData icon;
  const _WhiteButton({required this.label, required this.onTap, this.icon = Icons.arrow_forward_rounded});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary)),
              const SizedBox(width: 8),
              Icon(icon, size: 18, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class JunaActivePassCard extends StatelessWidget {
  final JunaPurchaseEntity purchase;
  final int others;
  const JunaActivePassCard({super.key, required this.purchase, this.others = 0});

  @override
  Widget build(BuildContext context) {
    final total = math.max(purchase.mealsTotal, 1);
    final remaining = purchase.mealsRemaining.clamp(0, total);
    final days = purchase.daysLeft;

    return Container(
      decoration: _greenCard(),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const _CardTexture(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(99)),
                      child: const Text('MON JUNA', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: _kMint, letterSpacing: 1.4)),
                    ),
                    const Spacer(),
                    if (others > 0)
                      GestureDetector(
                        onTap: () => context.push('/profile/juna'),
                        child: Text('+$others autre${others > 1 ? 's' : ''} pass', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _kMint)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  purchase.offerNameSnapshot ?? 'Le Juna',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$remaining', style: const TextStyle(fontSize: 52, height: 0.95, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -1.5)),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        'plat${remaining > 1 ? 's' : ''} restant${remaining > 1 ? 's' : ''}\nsur $total',
                        style: const TextStyle(fontSize: 13, height: 1.2, color: _kMint),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (total <= 12)
                  Row(
                    children: [
                      for (var i = 0; i < total; i++)
                        Expanded(
                          child: Container(
                            margin: EdgeInsets.only(right: i == total - 1 ? 0 : 5),
                            height: 7,
                            decoration: BoxDecoration(
                              color: i < total - remaining ? Colors.white.withValues(alpha: 0.25) : Colors.white,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                    ],
                  )
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: remaining / total,
                      minHeight: 7,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      color: Colors.white,
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        days <= 1 ? 'Expire aujourd’hui' : 'Encore $days jours · fin le ${formatDate(purchase.expiresAt)}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.8)),
                      ),
                    ),
                    _WhiteButton(
                      label: 'Commander',
                      icon: Icons.restaurant_rounded,
                      onTap: () => context.push('/profile/juna/${purchase.id}'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class JunaDiscoverCard extends StatelessWidget {
  const JunaDiscoverCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _greenCard(),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const _CardTexture(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titre à gauche, les 3 plats groupés à droite, sans déborder
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('#LePassMultiResto', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _kMint)),
                          SizedBox(height: 10),
                          Text.rich(
                            TextSpan(children: [
                              TextSpan(text: 'Un pass, plusieurs restos, '),
                              TextSpan(text: 'les plats que vous voulez.', style: TextStyle(color: _kOrangeSoft)),
                            ]),
                            style: TextStyle(fontSize: 22, height: 1.12, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 104,
                      height: 120,
                      child: Stack(
                        children: [
                          Positioned(right: 0, top: 0, child: _plate(_plates[0], 74)),
                          Positioned(left: 0, top: 46, child: _plate(_plates[1], 56)),
                          Positioned(right: 4, top: 62, child: _plate(_plates[2], 58)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                for (final line in const ['Payé une fois en Mobile Money', 'Aucun jour imposé'])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                          child: const Icon(Icons.check_rounded, size: 12, color: Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Text(line, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.88))),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                _WhiteButton(label: 'Voir les pass', onTap: () => context.push('/juna')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _plate(String asset, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: ClipOval(child: Image.asset(asset, fit: BoxFit.cover)),
      );
}
