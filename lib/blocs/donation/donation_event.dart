import 'package:equatable/equatable.dart';

import '../../services/donation/donation_service.dart';

/// Base class for all [DonationBloc] events.
abstract class DonationEvent extends Equatable {
  const DonationEvent();

  @override
  List<Object?> get props => [];
}

/// Requests loading available donation tiers and localized store prices.
class LoadDonationTiersRequested extends DonationEvent {
  const LoadDonationTiersRequested();
}

/// Initiates a purchase for the selected [tier].
class PurchaseDonationTierRequested extends DonationEvent {
  final DonationTier tier;

  const PurchaseDonationTierRequested(this.tier);

  @override
  List<Object?> get props => [tier];
}

/// Internal event emitted when the store reports a purchase status update.
class DonationPurchaseUpdated extends DonationEvent {
  final DonationPurchaseEvent event;

  const DonationPurchaseUpdated(this.event);

  @override
  List<Object?> get props => [event];
}

/// Clears transient purchase feedback (e.g. after showing a thank-you toast).
class ClearDonationFeedbackRequested extends DonationEvent {
  const ClearDonationFeedbackRequested();
}
