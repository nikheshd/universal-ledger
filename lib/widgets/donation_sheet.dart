import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/donation/donation_bloc.dart';
import '../blocs/donation/donation_event.dart';
import '../blocs/donation/donation_state.dart';
import '../services/donation/donation_service.dart';
import '../theme/app_theme.dart';
import 'app_notification.dart';

/// Shared top-right action button that opens the optional donation sheet.
class DonateIconButton extends StatelessWidget {
  const DonateIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('donate_action_button'),
      icon: const Icon(Icons.volunteer_activism_outlined),
      tooltip: 'Support Vidha',
      onPressed: () => showDonationSheet(context),
    );
  }
}

/// Opens the modal bottom sheet presenting optional donation tiers.
Future<void> showDonationSheet(BuildContext context) {
  DonationBloc? donationBloc;
  try {
    donationBloc = context.read<DonationBloc>();
    if (donationBloc.state.status == DonationStatus.initial ||
        donationBloc.state.status == DonationStatus.unavailable) {
      donationBloc.add(const LoadDonationTiersRequested());
    }
  } catch (_) {
    donationBloc = null;
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      if (donationBloc != null) {
        return BlocProvider.value(
          value: donationBloc,
          child: const _DonationSheetBody(),
        );
      }
      return BlocProvider(
        create: (_) => DonationBloc(donationService: PlayDonationService())
          ..add(const LoadDonationTiersRequested()),
        child: const _DonationSheetBody(),
      );
    },
  );
}

class _DonationSheetBody extends StatelessWidget {
  const _DonationSheetBody();

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BlocConsumer<DonationBloc, DonationState>(
      listener: (context, state) {
        if (state.status == DonationStatus.purchased && state.lastPurchasedTier != null) {
          context.read<DonationBloc>().add(const ClearDonationFeedbackRequested());
          Navigator.of(context).pop();
          AppNotification.show(
            context,
            'Thank you for your support! 😄',
          );
        } else if (state.status == DonationStatus.error && state.errorMessage != null) {
          AppNotification.show(context, state.errorMessage!);
          context.read<DonationBloc>().add(const ClearDonationFeedbackRequested());
        }
      },
      builder: (context, state) {
        final isLoading = state.status == DonationStatus.loading;
        final isUnavailable = state.status == DonationStatus.unavailable;
        final isPurchasing = state.status == DonationStatus.purchasing;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            styles.spacingMedium,
            0,
            styles.spacingMedium,
            styles.spacingLarge + 28 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                    ),
                    child: Icon(
                      Icons.volunteer_activism_rounded,
                      color: colorScheme.onPrimaryContainer,
                      size: 22,
                    ),
                  ),
                  SizedBox(width: styles.spacingSmall + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Support Vidha',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '100% optional. Zero ads, zero paywalls.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: styles.spacingMedium),
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                for (var i = 0; i < state.tiers.length; i++) ...[
                  _DonationTierCard(
                    tier: state.tiers[i],
                    isPurchasingThis: isPurchasing &&
                        state.activeProductId == state.tiers[i].productId,
                    isDisabled: isPurchasing ||
                        isUnavailable ||
                        !state.tiers[i].isAvailableForPurchase,
                    onTap: () {
                      context
                          .read<DonationBloc>()
                          .add(PurchaseDonationTierRequested(state.tiers[i]));
                    },
                  ),
                  if (i < state.tiers.length - 1)
                    SizedBox(height: styles.spacingSmall),
                ],
                if (isUnavailable) ...[
                  SizedBox(height: styles.spacingSmall + 4),
                  Text(
                    'Google Play Billing is unavailable on this device. Donations are supported on Android Play Store builds.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ] else if (state.tiers.every((t) => !t.isAvailableForPurchase)) ...[
                  SizedBox(height: styles.spacingSmall + 4),
                  Text(
                    'Store products are not live yet. Publish them in Google Play Console to enable checkout.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DonationTierCard extends StatelessWidget {
  final DonationTier tier;
  final bool isPurchasingThis;
  final bool isDisabled;
  final VoidCallback onTap;

  const _DonationTierCard({
    required this.tier,
    required this.isPurchasingThis,
    required this.isDisabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        onTap: isDisabled ? null : onTap,
        child: Padding(
          padding: EdgeInsets.all(styles.spacingMedium),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tier.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tier.tagline,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: styles.spacingSmall + 4),
              FilledButton.tonal(
                onPressed: isDisabled ? null : onTap,
                child: isPurchasingThis
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      )
                    : Text(tier.localizedPrice ?? 'Soon'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
