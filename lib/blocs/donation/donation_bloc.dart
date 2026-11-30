import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../services/donation/donation_service.dart';
import '../../services/logging/app_logger.dart';
import 'donation_event.dart';
import 'donation_state.dart';

/// Manages optional in-app donation tiers and purchase lifecycle.
class DonationBloc extends Bloc<DonationEvent, DonationState> {
  final DonationService donationService;
  StreamSubscription<DonationPurchaseEvent>? _purchaseSubscription;

  DonationBloc({required this.donationService}) : super(const DonationState()) {
    on<LoadDonationTiersRequested>(_onLoadTiers);
    on<PurchaseDonationTierRequested>(_onPurchaseTier);
    on<DonationPurchaseUpdated>(_onPurchaseUpdated);
    on<ClearDonationFeedbackRequested>(_onClearFeedback);

    _purchaseSubscription = donationService.purchaseEvents.listen(
      (event) => add(DonationPurchaseUpdated(event)),
    );
  }

  Future<void> _onLoadTiers(
    LoadDonationTiersRequested event,
    Emitter<DonationState> emit,
  ) async {
    emit(state.copyWith(
      status: DonationStatus.loading,
      clearErrorMessage: true,
    ));

    final tiers = await donationService.loadTiers();
    if (tiers == null) {
      emit(state.copyWith(
        status: DonationStatus.unavailable,
        tiers: DonationService.defaultTiers,
        clearActiveProductId: true,
      ));
      return;
    }

    emit(state.copyWith(
      status: DonationStatus.ready,
      tiers: tiers,
      clearActiveProductId: true,
    ));
  }

  Future<void> _onPurchaseTier(
    PurchaseDonationTierRequested event,
    Emitter<DonationState> emit,
  ) async {
    if (!event.tier.isAvailableForPurchase) {
      emit(state.copyWith(
        status: DonationStatus.error,
        errorMessage: 'This tier is not configured in Google Play Console yet.',
      ));
      return;
    }

    emit(state.copyWith(
      status: DonationStatus.purchasing,
      activeProductId: event.tier.productId,
      clearErrorMessage: true,
    ));

    try {
      final launched = await donationService.purchaseTier(event.tier);
      if (!launched) {
        emit(state.copyWith(
          status: DonationStatus.error,
          clearActiveProductId: true,
          errorMessage: 'Could not start the Google Play purchase flow.',
        ));
      }
    } catch (e, st) {
      AppLogger.error('DonationBloc', 'Purchase failed for ${event.tier.productId}', e, st);
      emit(state.copyWith(
        status: DonationStatus.error,
        clearActiveProductId: true,
        errorMessage: 'Purchase failed: $e',
      ));
    }
  }

  void _onPurchaseUpdated(
    DonationPurchaseUpdated event,
    Emitter<DonationState> emit,
  ) {
    final purchaseEvent = event.event;
    switch (purchaseEvent.status) {
      case PurchaseStatus.pending:
        emit(state.copyWith(
          status: DonationStatus.purchasing,
          activeProductId: purchaseEvent.productId,
          clearErrorMessage: true,
        ));
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        final matchedTier = state.tiers.firstWhere(
          (t) => t.productId == purchaseEvent.productId,
          orElse: () => DonationService.defaultTiers.first,
        );
        emit(state.copyWith(
          status: DonationStatus.purchased,
          lastPurchasedTier: matchedTier,
          clearActiveProductId: true,
          clearErrorMessage: true,
        ));
      case PurchaseStatus.canceled:
        emit(state.copyWith(
          status: DonationStatus.ready,
          clearActiveProductId: true,
          clearErrorMessage: true,
        ));
      case PurchaseStatus.error:
        emit(state.copyWith(
          status: DonationStatus.error,
          clearActiveProductId: true,
          errorMessage: purchaseEvent.errorMessage ?? 'Purchase failed.',
        ));
    }
  }

  void _onClearFeedback(
    ClearDonationFeedbackRequested event,
    Emitter<DonationState> emit,
  ) {
    emit(state.copyWith(
      status: DonationStatus.ready,
      clearLastPurchasedTier: true,
      clearErrorMessage: true,
    ));
  }

  @override
  Future<void> close() async {
    await _purchaseSubscription?.cancel();
    await donationService.dispose();
    return super.close();
  }
}
