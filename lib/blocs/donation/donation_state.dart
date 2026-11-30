import 'package:equatable/equatable.dart';

import '../../services/donation/donation_service.dart';

/// Lifecycle status of the donation flow.
enum DonationStatus {
  initial,
  loading,
  ready,
  unavailable,
  purchasing,
  purchased,
  error,
}

/// Immutable state emitted by [DonationBloc].
class DonationState extends Equatable {
  final DonationStatus status;
  final List<DonationTier> tiers;
  final String? activeProductId;
  final DonationTier? lastPurchasedTier;
  final String? errorMessage;

  const DonationState({
    this.status = DonationStatus.initial,
    this.tiers = DonationService.defaultTiers,
    this.activeProductId,
    this.lastPurchasedTier,
    this.errorMessage,
  });

  /// Returns a copy of this state with selectively updated fields.
  DonationState copyWith({
    DonationStatus? status,
    List<DonationTier>? tiers,
    String? activeProductId,
    bool clearActiveProductId = false,
    DonationTier? lastPurchasedTier,
    bool clearLastPurchasedTier = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return DonationState(
      status: status ?? this.status,
      tiers: tiers ?? this.tiers,
      activeProductId: clearActiveProductId ? null : (activeProductId ?? this.activeProductId),
      lastPurchasedTier: clearLastPurchasedTier ? null : (lastPurchasedTier ?? this.lastPurchasedTier),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        tiers,
        activeProductId,
        lastPurchasedTier,
        errorMessage,
      ];
}
