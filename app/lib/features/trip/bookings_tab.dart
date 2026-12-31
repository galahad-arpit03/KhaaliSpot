import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/rules.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../home.dart';

class BookingsTab extends ConsumerWidget {
  const BookingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    return TabBody(
      title: context.tr('Your bookings', 'आपकी बुकिंग'),
      children: ref
          .watch(driverBookingsProvider)
          .when(
            skipLoadingOnReload: true,
            loading: () => const [Loading()],
            error: (e, _) => [
              ErrorView(e, () => ref.invalidate(driverBookingsProvider)),
            ],
            data: (all) {
              if (all.isEmpty) {
                return [
                  EmptyView(
                    title: context.tr('No bookings yet', 'अभी कोई बुकिंग नहीं'),
                    body: context.tr(
                      'Your entry codes and passes will be here.',
                      'आपके एंट्री कोड और पास यहाँ दिखेंगे।',
                    ),
                    action: context.tr('Find parking', 'पार्किंग खोजें'),
                    onAction: () => ref.read(tabProvider.notifier).state = 0,
                  ),
                ];
              }
              bool current(Booking b) => switch (Rules.status(b, now)) {
                BookingStatus.completed ||
                BookingStatus.cancelled ||
                BookingStatus.noShow => false,
                _ => true,
              };
              final active = all.where(current).toList();
              final past = all.where((b) => !current(b)).toList();
              return [
                for (final b in active) BookingCard(b),
                if (past.isNotEmpty) Heading(context.tr('Past', 'पुरानी')),
                for (final b in past) BookingCard(b),
              ];
            },
          ),
    );
  }
}

class BookingCard extends ConsumerWidget {
  const BookingCard(this.booking, {super.key});
  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final day = Rules.currentDay(booking, now);
    final space = ref
        .watch(
          spaceProvider(day == null ? booking.spaceId : booking.spaceIdOn(day)),
        )
        .valueOrNull;
    final t = Theme.of(context).textTheme;
    return Panel(
      onTap: () => context.go('/home/booking/${booking.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(space?.title ?? '…', style: t.titleMedium)),
              const SizedBox(width: 8),
              StatusTag(Rules.status(booking, now)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            day == null
                ? '${context.day(booking.days.first)} ·  ${context.pass(booking.pass)}'
                : '${context.day(day)} ·  ${context.hours(booking.startMinute, booking.endOn(day))}',
          ),
          Text(
            '${booking.vehicleNumber} ·  ${context.pass(booking.pass)}',
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }
}
