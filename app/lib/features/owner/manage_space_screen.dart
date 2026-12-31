import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/rules.dart';
import '../../core/theme.dart';
import '../../data/mock_store.dart';
import '../../data/repositories.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../driver/space_screen.dart' show WeekdayRow;
import 'owner_tabs.dart';

class ManageSpaceScreen extends ConsumerWidget {
  const ManageSpaceScreen(this.id, {super.key});
  final String id;

  Future<void> _toggleDay(
    BuildContext context,
    WidgetRef ref,
    Space s,
    String day,
  ) async {
    final repo = ref.read(spaceRepoProvider);
    final block = !s.blockedDays.contains(day);
    try {
      await repo.setBlocked(id, day, blocked: block);
    } on AppException catch (e) {
      if (e.failure != Failure.dayBooked || !context.mounted) rethrow;
      final yes = await confirm(
        context,
        title: context.tr(
          '${context.day(day)} is booked',
          '${context.day(day)} बुक है',
        ),
        body: context.tr(
          'Blocking it cancels the driver’s parking for that day and refunds them in full.',
          'इसे बंद करने पर ड्राइवर की उस दिन की पार्किंग रद्द होगी और उसे पूरा पैसा वापस मिलेगा।',
        ),
        yes: context.tr('Block and refund', 'बंद करें और पैसा लौटाएँ'),
        danger: true,
      );
      if (yes) {
        await repo.setBlocked(id, day, blocked: true, cancelBooking: true);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(spaceProvider(id)).valueOrNull;
    if (s == null) return const KsPage(title: '', children: [Loading()]);
    final now = ref.watch(nowProvider);
    final bookings = ref.watch(ownerBookingsProvider).valueOrNull ?? const [];
    final booked = {
      for (final b in bookings)
        if (b.cancelledAt == null)
          for (final d in b.activeDays)
            if (b.spaceIdOn(d) == id) d,
    };
    final days = [
      for (var i = 0; i < 28; i++) DateTime(now.year, now.month, now.day + i),
    ].where((d) => s.weekdays.contains(d.weekday)).map(dayKey).toList();
    final repo = ref.read(spaceRepoProvider);
    final share = Rules.split(s.pricePerDay, society: s.societyShare).owner;
    final live = s.status == ListingStatus.live;

    return KsPage(
      title: s.title,
      actions: [
        Center(child: ListingTag(s.status)),
        const SizedBox(width: 20),
      ],
      children: [
        SizedBox(height: 160, child: SpaceImage(s)),
        const SizedBox(height: 14),
        if (s.status == ListingStatus.inReview) ...[
          Notice(
            context.tr(
              'We check every space before drivers can see it.',
              'ड्राइवरों को दिखने से पहले हर जगह की जाँच होती है।',
            ),
            icon: Icons.fact_check_outlined,
          ),
          ActionButton(
            key: const ValueKey('approve'),
            label: context.tr('Approve it (preview)', 'मंज़ूर करें (प्रीव्यू)'),
            onPressed: () => repo.setStatus(id, ListingStatus.live),
          ),
          const SizedBox(height: 12),
        ],
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Fact(
                context.tr('Drivers pay per day', 'ड्राइवर रोज़ देंगे'),
                context.money(s.pricePerDay),
              ),
              Fact(
                context.tr('You receive per day', 'आपको रोज़ मिलेगा'),
                context.money(share),
              ),
              Fact(
                context.tr('Free', 'खाली'),
                context.hours(s.startMinute, s.endMinute),
              ),
              const SizedBox(height: 8),
              HoursBar(
                start: s.startMinute,
                end: s.endMinute,
                ownerBack: s.returnMinute,
              ),
              const SizedBox(height: 12),
              WeekdayRow(s.weekdays),
            ],
          ),
        ),
        _PriceEditor(s),
        Heading(context.tr('Need it yourself?', 'खुद चाहिए?')),
        Text(
          context.tr(
            'Tap a day to block it. Yellow days are booked.',
            'दिन बंद करने के लिए उस पर टैप करें। पीले दिन बुक हैं।',
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final d in days)
              ActionChip(
                key: ValueKey('day-$d'),
                backgroundColor: s.blockedDays.contains(d)
                    ? Ks.line
                    : booked.contains(d)
                    ? Ks.kerb
                    : Colors.white,
                label: Text(
                  s.blockedDays.contains(d)
                      ? context.tr(
                          '${context.day(d)} ·  blocked',
                          '${context.day(d)} ·  बंद',
                        )
                      : context.day(d),
                ),
                onPressed: () =>
                    guard(context, () => _toggleDay(context, ref, s, d)),
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (live || s.status == ListingStatus.paused)
          ActionButton(
            outlined: true,
            icon: live ? Icons.pause : Icons.play_arrow,
            label: live
                ? context.tr('Pause new bookings', 'नई बुकिंग रोकें')
                : context.tr('Accept bookings again', 'फिर से बुकिंग लें'),
            onPressed: () => repo.setStatus(
              id,
              live ? ListingStatus.paused : ListingStatus.live,
            ),
          ),
        if (live) ...[
          const SizedBox(height: 10),
          ActionButton(
            key: const ValueKey('sample-booking'),
            outlined: true,
            label: context.tr(
              'Add a sample booking (preview)',
              'नमूना बुकिंग जोड़ें (प्रीव्यू)',
            ),
            onPressed: () async {
              final bookings = ref.read(bookingRepoProvider);
              if (bookings is! MockBookingRepository) return;
              await bookings.addSampleBooking(id);
              if (!context.mounted) return;
              ref.read(tabProvider.notifier).state = 1;
              context.go('/home');
            },
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

class _PriceEditor extends ConsumerStatefulWidget {
  const _PriceEditor(this.space);
  final Space space;

  @override
  ConsumerState<_PriceEditor> createState() => _PriceEditorState();
}

class _PriceEditorState extends ConsumerState<_PriceEditor> {
  late double _price = widget.space.pricePerDay.toDouble();

  @override
  Widget build(BuildContext context) {
    final changed = _price.round() != widget.space.pricePerDay;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
              'Price: ${context.money(_price.round())} a day',
              'कीमत: ${context.money(_price.round())} / दिन',
            ),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Slider(
            value: _price,
            min: 50,
            max: 400,
            divisions: 35,
            activeColor: Ks.free,
            label: context.money(_price.round()),
            onChanged: (v) => setState(() => _price = v),
          ),
          if (changed)
            ActionButton(
              label: context.tr('Save price', 'कीमत सेव करें'),
              onPressed: () => ref
                  .read(spaceRepoProvider)
                  .setPrice(widget.space.id, _price.round()),
            )
          else
            Text(
              context.tr(
                'A new price applies to new bookings only.',
                'नई कीमत सिर्फ़ नई बुकिंग पर लागू होगी।',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
