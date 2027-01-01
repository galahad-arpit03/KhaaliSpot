import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/rules.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../driver/search_tab.dart' show TimeField;
import '../home.dart';

class ListingTag extends StatelessWidget {
  const ListingTag(this.status, {super.key});
  final ListingStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, ink) = switch (status) {
      ListingStatus.live => (Ks.freeSoft, Ks.free),
      ListingStatus.inReview => (Ks.kerbSoft, Ks.asphalt),
      ListingStatus.paused => (Ks.ground, Ks.slate),
      ListingStatus.rejected => (Ks.stopSoft, Ks.stop),
    };
    return Tag(context.listing(status), color: bg, ink: ink);
  }
}

class SpacesTab extends ConsumerWidget {
  const SpacesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return TabBody(
      title: context.tr('Your spaces', 'आपकी जगहें'),
      children: ref
          .watch(mySpacesProvider)
          .when(
            skipLoadingOnReload: true,
            loading: () => const [Loading()],
            error: (e, _) => [
              ErrorView(e, () => ref.invalidate(mySpacesProvider)),
            ],
            data: (spaces) => [
              if (spaces.isEmpty)
                EmptyView(
                  title: context.tr(
                    'Is your parking empty right now?',
                    'क्या आपकी पार्किंग अभी खाली है?',
                  ),
                  body: context.tr(
                    'List the hours you are away and choose your price.',
                    'जब आप बाहर रहते हैं वे घंटे और अपनी कीमत चुनें।',
                  ),
                ),
              for (final s in spaces)
                Panel(
                  padding: EdgeInsets.zero,
                  onTap: () => context.go('/home/manage/${s.id}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 110, child: SpaceImage(s, radius: 0)),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(s.title, style: t.titleMedium),
                                ),
                                ListingTag(s.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${context.money(s.pricePerDay)} ·  ${context.hours(s.startMinute, s.endMinute)}',
                            ),
                            const SizedBox(height: 10),
                            HoursBar(
                              start: s.startMinute,
                              end: s.endMinute,
                              ownerBack: s.returnMinute,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              ActionButton(
                key: const ValueKey('add-space'),
                icon: Icons.add,
                label: context.tr('List a space', 'जगह जोड़ें'),
                onPressed: () async => context.go('/home/add-space'),
              ),
            ],
          ),
    );
  }
}

class OwnerBookingsTab extends ConsumerWidget {
  const OwnerBookingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    return TabBody(
      title: context.tr('Who is parking', 'कौन पार्क कर रहा है'),
      children: ref
          .watch(ownerBookingsProvider)
          .when(
            skipLoadingOnReload: true,
            loading: () => const [Loading()],
            error: (e, _) => [
              ErrorView(e, () => ref.invalidate(ownerBookingsProvider)),
            ],
            data: (all) => all.isEmpty
                ? [
                    EmptyView(
                      title: context.tr(
                        'No bookings yet',
                        'अभी कोई बुकिंग नहीं',
                      ),
                      body: context.tr(
                        'When a driver books your space, their vehicle and times show here.',
                        'जब कोई आपकी जगह बुक करेगा, उसका वाहन और समय यहाँ दिखेगा।',
                      ),
                    ),
                  ]
                : [for (final b in all) _OwnerBooking(b, now)],
          ),
    );
  }
}

class _OwnerBooking extends ConsumerWidget {
  const _OwnerBooking(this.b, this.now);
  final Booking b;
  final DateTime now;

  Future<void> _early(BuildContext context, WidgetRef ref, String day) async {
    var minute = b.earlyReturns[day] ?? b.endOn(day) - 60;
    if (minute < b.startMinute) minute = b.startMinute;
    final chosen = await showDialog<int>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(c.tr('When will you be back?', 'आप कब लौटेंगे?')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                c.tr(
                  'The driver can move or take a refund for ${c.day(day)}. If they are already parked, we ask them to leave early.',
                  'ड्राइवर ${c.day(day)} के लिए जगह बदल सकता है या पैसा वापस ले सकता है। अगर गाड़ी खड़ी है तो हम जल्दी निकलने को कहेंगे।',
                ),
              ),
              const SizedBox(height: 16),
              TimeField(
                label: c.tr('Back at', 'लौटने का समय'),
                value: minute,
                min: b.startMinute,
                max: b.endOn(day),
                onChanged: (v) => set(() => minute = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(c.tr('Go back', 'वापस')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, minute),
              child: Text(c.tr('Tell the driver', 'ड्राइवर को बताएँ')),
            ),
          ],
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    await ref.read(bookingRepoProvider).returnEarly(b.id, day, chosen);
    if (context.mounted) {
      toast(context, context.tr('Driver notified', 'ड्राइवर को बता दिया'));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = Rules.currentDay(b, now);
    final t = Theme.of(context).textTheme;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(b.vehicleNumber, style: t.titleLarge)),
              StatusTag(Rules.status(b, now)),
            ],
          ),
          Text('${b.driverName} ·  ${context.vehicleSize(b.vehicleSize)}'),
          const SizedBox(height: 8),
          Text(
            day == null
                ? '${context.day(b.days.first)} – ${context.day(b.days.last)}'
                : context.tr(
                    'Next: ${context.day(day)}, ${context.hours(b.startMinute, b.endOn(day))}',
                    'अगला: ${context.day(day)}, ${context.hours(b.startMinute, b.endOn(day))}',
                  ),
            style: t.titleSmall,
          ),
          if (day != null) ...[
            if (b.earlyReturns[day] != null)
              Text(
                context.tr(
                  'You said you will be back at ${context.time(b.earlyReturns[day]!)}',
                  'आपने ${context.time(b.earlyReturns[day]!)} लौटने को कहा है',
                ),
              ),
            const SizedBox(height: 12),
            ActionButton(
              outlined: true,
              label: context.tr(
                'I am coming back early',
                'मैं जल्दी लौट रहा/रही हूँ',
              ),
              onPressed: () => _early(context, ref, day),
            ),
          ],
        ],
      ),
    );
  }
}

class EarningsTab extends ConsumerWidget {
  const EarningsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final bookings = ref.watch(ownerBookingsProvider).valueOrNull ?? const [];
    final spaces = {
      for (final s
          in ref.watch(mySpacesProvider).valueOrNull ?? const <Space>[])
        s.id: s,
    };
    var earned = 0, coming = 0;
    final rows = <(String, Booking, int)>[];
    for (final b in bookings) {
      final share = Rules.split(
        b.pricePerDay,
        society: spaces[b.spaceId]?.societyShare ?? false,
      ).owner;
      for (final d in b.activeDays) {
        if (b.movedDays.containsKey(d) || !Rules.ownerPaidFor(b, d)) continue;
        if (!atMinute(d, b.endOn(d)).isAfter(now)) {
          earned += share;
          rows.add((d, b, share));
        } else if (b.cancelledAt == null) {
          coming += share;
        }
      }
    }
    rows.sort((a, b) => b.$1.compareTo(a.$1));
    final t = Theme.of(context).textTheme;
    return TabBody(
      title: context.tr('Earnings', 'कमाई'),
      children: [
        Panel(
          color: Ks.asphalt,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Earned so far', 'अब तक की कमाई'),
                  style: t.titleSmall!.copyWith(color: Ks.paint),
                ),
                Text(
                  context.money(earned),
                  style: t.displaySmall!.copyWith(color: Ks.kerb),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    '${context.money(coming)} more from booked days',
                    'बुक दिनों से ${context.money(coming)} और',
                  ),
                  style: t.bodyMedium!.copyWith(color: Ks.paint),
                ),
              ],
            ),
          ),
        ),
        Notice(
          context.tr(
            'Sample earnings. In the live app, payouts go to your UPI or bank every week.',
            'नमूना कमाई। असली ऐप में हर हफ़्ते पैसा आपके UPI या बैंक में आएगा।',
          ),
        ),
        Heading(context.tr('Completed days', 'पूरे हुए दिन')),
        if (rows.isEmpty)
          Text(
            context.tr(
              'Each finished parking day will be listed here.',
              'हर पूरा हुआ दिन यहाँ दिखेगा।',
            ),
          ),
        for (final (day, b, share) in rows.take(60))
          Fact(
            '${context.day(day)} ·  ${b.vehicleNumber}',
            context.money(share),
          ),
      ],
    );
  }
}
