import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:universal_ledger/blocs/donation/donation_bloc.dart';
import 'package:universal_ledger/blocs/donation/donation_event.dart';
import 'package:universal_ledger/blocs/donation/donation_state.dart';
import 'package:universal_ledger/services/donation/donation_service.dart';
import 'package:universal_ledger/widgets/donation_sheet.dart';

class _FakeDonationService implements DonationService {
  final StreamController<DonationPurchaseEvent> controller =
      StreamController<DonationPurchaseEvent>.broadcast();

  List<DonationTier>? tiersToReturn;
  bool purchaseResult = true;

  @override
  Stream<DonationPurchaseEvent> get purchaseEvents => controller.stream;

  @override
  Future<List<DonationTier>?> loadTiers() async => tiersToReturn;

  @override
  Future<bool> purchaseTier(DonationTier tier) async => purchaseResult;

  @override
  Future<void> dispose() async {
    await controller.close();
  }
}

void main() {
  group('DonationBloc', () {
    late _FakeDonationService fakeService;

    setUp(() {
      fakeService = _FakeDonationService();
    });

    tearDown(() async {
      await fakeService.dispose();
    });

    blocTest<DonationBloc, DonationState>(
      'emits unavailable when billing store is unavailable',
      build: () {
        fakeService.tiersToReturn = null;
        return DonationBloc(donationService: fakeService);
      },
      act: (bloc) => bloc.add(const LoadDonationTiersRequested()),
      expect: () => [
        const DonationState(status: DonationStatus.loading),
        const DonationState(
          status: DonationStatus.unavailable,
          tiers: DonationService.defaultTiers,
        ),
      ],
    );

    blocTest<DonationBloc, DonationState>(
      'emits ready with loaded tiers when store responds',
      build: () {
        fakeService.tiersToReturn = [
          DonationTier(
            productId: 'donate_basic',
            title: 'Basic',
            tagline: 'A tiny blip in your ledger, a huge boost to mine.',
            productDetails: ProductDetails(
              id: 'donate_basic',
              title: 'Basic',
              description: 'Basic',
              price: r'$1.99',
              rawPrice: 1.99,
              currencyCode: 'USD',
            ),
          ),
        ];
        return DonationBloc(donationService: fakeService);
      },
      act: (bloc) => bloc.add(const LoadDonationTiersRequested()),
      expect: () => [
        const DonationState(status: DonationStatus.loading),
        isA<DonationState>()
            .having((s) => s.status, 'status', DonationStatus.ready)
            .having((s) => s.tiers.first.localizedPrice, 'price', r'$1.99'),
      ],
    );

    blocTest<DonationBloc, DonationState>(
      'emits purchasing then purchased when purchase succeeds',
      build: () {
        final tier = DonationTier(
          productId: 'donate_vip',
          title: 'VIP',
          tagline: 'Unlocks absolutely nothing. Pure bragging rights.',
          productDetails: ProductDetails(
            id: 'donate_vip',
            title: 'VIP',
            description: 'VIP',
            price: r'$9.99',
            rawPrice: 9.99,
            currencyCode: 'USD',
          ),
        );
        fakeService.tiersToReturn = [tier];
        return DonationBloc(donationService: fakeService);
      },
      act: (bloc) async {
        bloc.add(const LoadDonationTiersRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(PurchaseDonationTierRequested(bloc.state.tiers.first));
        await Future<void>.delayed(Duration.zero);
        fakeService.controller.add(
          const DonationPurchaseEvent(
            productId: 'donate_vip',
            status: PurchaseStatus.purchased,
          ),
        );
      },
      expect: () => [
        const DonationState(status: DonationStatus.loading),
        isA<DonationState>().having((s) => s.status, 'status', DonationStatus.ready),
        isA<DonationState>()
            .having((s) => s.status, 'status', DonationStatus.purchasing)
            .having((s) => s.activeProductId, 'activeProductId', 'donate_vip'),
        isA<DonationState>()
            .having((s) => s.status, 'status', DonationStatus.purchased)
            .having((s) => s.lastPurchasedTier?.title, 'tier', 'VIP'),
      ],
    );
  });

  testWidgets('DonateIconButton opens sheet with Basic, Premium, and VIP tiers',
      (tester) async {
    final fakeService = _FakeDonationService()..tiersToReturn = null;
    final bloc = DonationBloc(donationService: fakeService);
    addTearDown(() async {
      await bloc.close();
      await fakeService.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: Scaffold(
            appBar: AppBar(
              actions: const [DonateIconButton()],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('donate_action_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Support Vidha'), findsOneWidget);
    expect(find.text('Basic'), findsOneWidget);
    expect(find.text('Premium'), findsOneWidget);
    expect(find.text('VIP'), findsOneWidget);
  });
}
