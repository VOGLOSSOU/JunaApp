import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/errors/app_exception.dart';
import '../../data/repositories/juna_repository.dart';
import '../../domain/entities/juna_offer_entity.dart';

class JunaOffersState {
  final List<JunaOfferEntity> items;
  final bool isLoading;
  final AppException? error;

  const JunaOffersState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  JunaOffersState copyWith({
    List<JunaOfferEntity>? items,
    bool? isLoading,
    AppException? error,
    bool clearError = false,
  }) {
    return JunaOffersState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class JunaOffersController extends StateNotifier<JunaOffersState> {
  final JunaRepository _repo;
  int _loadVersion = 0;

  JunaOffersController(this._repo) : super(const JunaOffersState());

  Future<void> load({bool forceRefresh = false}) async {
    if (!forceRefresh && state.items.isNotEmpty) return;
    final version = ++_loadVersion;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final offers = await _repo.getOffers();
      if (!mounted || version != _loadVersion) return;
      state = state.copyWith(items: offers, isLoading: false);
    } catch (e) {
      if (!mounted || version != _loadVersion) return;
      state = state.copyWith(isLoading: false, error: extractException(e));
    }
  }
}

final junaOffersControllerProvider =
    StateNotifierProvider<JunaOffersController, JunaOffersState>((ref) {
  return JunaOffersController(ref.read(junaRepositoryProvider));
});
