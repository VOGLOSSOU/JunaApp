import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/juna_offer_entity.dart';

const _mealTypeLabels = {'LUNCH': 'Déjeuner', 'DINNER': 'Dîner'};

class JunaOfferCard extends StatelessWidget {
  final JunaOfferEntity offer;
  const JunaOfferCard({super.key, required this.offer});

  @override
  Widget build(BuildContext context) {
    final providers = offer.providers;
    final totalMeals = offer.totalMeals;

    return Semantics(
      button: true,
      label: '${offer.name}, $totalMeals plats, ${offer.validityDays} jours, '
          '${formatPrice(offer.price)} le pass',
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEAEDE9)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/juna/${offer.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 100,
                  width: double.infinity,
                  child: Stack(fit: StackFit.expand, children: [
                    Container(color: AppColors.primary),
                    const Center(
                      child: Icon(Icons.confirmation_number_outlined,
                          color: Colors.white, size: 36),
                    ),
                    if (offer.promoLabel != null)
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(offer.promoLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 10,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                        ),
                      ),
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _mealTypeLabels[offer.mealType] ?? offer.mealType,
                          style: const TextStyle(
                              fontSize: 10,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary),
                        ),
                      ),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text.rich(
                        TextSpan(
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textSecondary),
                          children: [
                            TextSpan(
                                text:
                                    '$totalMeals plat${totalMeals > 1 ? 's' : ''}'),
                            if (offer.bonusMeals > 0)
                              TextSpan(
                                text:
                                    ' (dont ${offer.bonusMeals} offert${offer.bonusMeals > 1 ? 's' : ''})',
                                style: const TextStyle(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600),
                              ),
                            TextSpan(text: ' · ${offer.validityDays} jours'),
                          ],
                        ),
                      ),
                      if (providers.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            SizedBox(
                              height: 22,
                              child: Stack(
                                children: [
                                  for (var i = 0;
                                      i < providers.length.clamp(0, 4);
                                      i++)
                                    Positioned(
                                      left: i * 16.0,
                                      child: Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.primarySurface,
                                          border: Border.all(
                                              color: Colors.white, width: 2),
                                        ),
                                        child: ClipOval(
                                          child: providers[i].logo != null
                                              ? CachedNetworkImage(
                                                  imageUrl: providers[i].logo!,
                                                  fit: BoxFit.cover,
                                                  errorWidget: (_, __, ___) =>
                                                      _initials(
                                                          providers[i]
                                                              .businessName),
                                                )
                                              : _initials(
                                                  providers[i].businessName),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            SizedBox(width: providers.length.clamp(0, 4) * 16.0 + 4),
                            Expanded(
                              child: Text(
                                '${providers.length} restaurant${providers.length > 1 ? 's' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.only(top: 8),
                        decoration: const BoxDecoration(
                          border: Border(
                              top: BorderSide(color: AppColors.divider)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              formatPrice(offer.price),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.accent,
                              ),
                            ),
                            const Text('le pass',
                                style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _initials(String name) {
    final initials =
        name.isNotEmpty ? name.substring(0, name.length.clamp(0, 2)).toUpperCase() : '?';
    return Center(
      child: Text(initials,
          style: const TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: AppColors.primary)),
    );
  }
}
