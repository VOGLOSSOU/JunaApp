import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/juna_repository.dart';
import '../../domain/entities/juna_offer_entity.dart';

final junaOfferDetailProvider = FutureProvider.autoDispose
    .family<JunaOfferEntity, String>((ref, id) async {
  ref.keepAlive();
  return ref.watch(junaRepositoryProvider).getOfferById(id);
});

// L'achat doit toujours utiliser l'état courant de l'offre (plats toujours
// actifs, offre toujours publiée), jamais le cache de navigation.
final junaCheckoutOfferProvider = FutureProvider.autoDispose
    .family<JunaOfferEntity, String>((ref, id) async {
  return ref.watch(junaRepositoryProvider).getOfferById(id, forceRefresh: true);
});

Future<void> refreshJunaOfferDetail(WidgetRef ref, String id) async {
  ref.invalidate(junaOfferDetailProvider(id));
}
