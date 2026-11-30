import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../logging/app_logger.dart';

/// Metadata for a single consumable donation tier.
class DonationTier extends Equatable {
  /// Google Play product ID for this tier.
  final String productId;

  /// Display title shown in the donation sheet.
  final String title;

  /// Humorous tagline shown beneath the tier title.
  final String tagline;

  /// Store product details returned by Google Play Billing, if available.
  final ProductDetails? productDetails;

  const DonationTier({
    required this.productId,
    required this.title,
    required this.tagline,
    this.productDetails,
  });

  /// Returns the localized price from Play Store, or `null` if not yet loaded.
  String? get localizedPrice => productDetails?.price;

  /// Whether this tier is ready to be purchased from the store.
  bool get isAvailableForPurchase => productDetails != null;

  /// Returns a copy of this tier with updated store [productDetails].
  DonationTier copyWith({ProductDetails? productDetails}) {
    return DonationTier(
      productId: productId,
      title: title,
      tagline: tagline,
      productDetails: productDetails ?? this.productDetails,
    );
  }

  @override
  List<Object?> get props => [productId, title, tagline, productDetails?.id, productDetails?.price];
}

/// Result of a store purchase update forwarded from the billing stream.
class DonationPurchaseEvent extends Equatable {
  final String productId;
  final PurchaseStatus status;
  final String? errorMessage;

  const DonationPurchaseEvent({
    required this.productId,
    required this.status,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [productId, status, errorMessage];
}

/// Abstract contract for querying and purchasing optional donation tiers.
abstract class DonationService {
  /// Default ordered list of supported donation tiers.
  static const List<DonationTier> defaultTiers = [
    DonationTier(
      productId: 'donate_basic',
      title: 'Basic',
      tagline: 'A tiny blip in your ledger, a huge boost to mine.',
    ),
    DonationTier(
      productId: 'donate_premium',
      title: 'Premium',
      tagline: 'Paying the CEO, QA, and Support team (all me).',
    ),
    DonationTier(
      productId: 'donate_vip',
      title: 'VIP',
      tagline: 'Unlocks absolutely nothing. Pure bragging rights.',
    ),
  ];

  /// Stream of normalized purchase status events.
  Stream<DonationPurchaseEvent> get purchaseEvents;

  /// Loads available donation tiers and their localized store prices.
  ///
  /// Returns `null` if the billing store is unavailable on this device/platform.
  Future<List<DonationTier>?> loadTiers();

  /// Initiates a consumable purchase for the given [tier].
  Future<bool> purchaseTier(DonationTier tier);

  /// Releases any internal stream subscriptions.
  Future<void> dispose();
}

/// Google Play Billing implementation of [DonationService] via `in_app_purchase`.
class PlayDonationService implements DonationService {
  final InAppPurchase _inAppPurchase;
  final StreamController<DonationPurchaseEvent> _purchaseEventsController =
      StreamController<DonationPurchaseEvent>.broadcast();

  StreamSubscription<List<PurchaseDetails>>? _subscription;

  PlayDonationService({InAppPurchase? inAppPurchase})
      : _inAppPurchase = inAppPurchase ?? InAppPurchase.instance;

  @override
  Stream<DonationPurchaseEvent> get purchaseEvents => _purchaseEventsController.stream;

  void _ensureListening() {
    _subscription ??= _inAppPurchase.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (Object error) {
        _purchaseEventsController.add(
          DonationPurchaseEvent(
            productId: '',
            status: PurchaseStatus.error,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.pendingCompletePurchase) {
        try {
          await _inAppPurchase.completePurchase(purchase);
        } catch (e, st) {
          AppLogger.error('DonationService', 'Failed to complete purchase ${purchase.productID}', e, st);
        }
      }

      _purchaseEventsController.add(
        DonationPurchaseEvent(
          productId: purchase.productID,
          status: purchase.status,
          errorMessage: purchase.error?.message,
        ),
      );
    }
  }

  @override
  Future<List<DonationTier>?> loadTiers() async {
    try {
      final available = await _inAppPurchase.isAvailable();
      if (!available) return null;

      _ensureListening();

      final productIds = DonationService.defaultTiers.map((t) => t.productId).toSet();
      final response = await _inAppPurchase.queryProductDetails(productIds);

      final detailsById = {
        for (final details in response.productDetails) details.id: details,
      };

      return DonationService.defaultTiers
          .map((tier) => tier.copyWith(productDetails: detailsById[tier.productId]))
          .toList();
    } catch (e) {
      // Unsupported desktop platforms or missing Play Services return unavailable.
      AppLogger.warn('DonationService', 'Billing unavailable', e);
      return null;
    }
  }

  @override
  Future<bool> purchaseTier(DonationTier tier) async {
    final details = tier.productDetails;
    if (details == null) return false;

    _ensureListening();
    final param = PurchaseParam(productDetails: details);
    return _inAppPurchase.buyConsumable(purchaseParam: param, autoConsume: true);
  }

  @override
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    await _purchaseEventsController.close();
  }
}
