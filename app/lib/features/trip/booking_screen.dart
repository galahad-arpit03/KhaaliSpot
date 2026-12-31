import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/reminders.dart';
import '../../core/rules.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class BookingScreen extends ConsumerWidget {
  const BookingScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(bookingProvider(id))
      .when(
        skipLoadingOnReload: true,
        loading: () => const KsPage(title: '', children: [Loading()]),
        error: (e, _) => KsPage(
          title: '',
          children: [ErrorView(e, () => ref.invalidate(bookingProvider(id)))],
        ),
        data: (b) => _Booking(b),
      );
}

class _Booking extends ConsumerWidget {
  const _Booking(this.b);
  final Booking b;

  Future<void> _directions(BuildContext context, Space s) async {
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${s.lat},${s.lng}',
    });
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && context.mounted) {
      toast(
        context,
        context.tr('No maps app could be opened.', 'कोई मैप ऐप नहीं खुला।'),
      );
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final refund = Rules.cancellationRefund(b, ref.read(nowProvider));
    final yes = await confirm(
      context,
      title: context.tr('Cancel this booking?', 'यह बुकिंग रद्द करें?'),
      body: context.tr(
        'You will get ${context.money(refund)} back for unused days.',
        'बचे हुए दिनों के ${context.money(refund)} वापस मिलेंगे।',
      ),
      yes: context.tr('Cancel booking', 'बुकिंग रद्द करें'),
      danger: true,
    );
    if (!yes) return;
    final actual = await ref.read(bookingRepoProvider).cancel(b.id);
    if (context.mounted) {
      toast(
        context,
        context.tr(
          'Cancelled. Refund: ${context.money(actual)}',
          'रद्द हो गई। वापसी: ${context.money(actual)}',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final status = Rules.status(b, now);
    final day = Rules.currentDay(b, now);
    final space = ref
        .watch(spaceProvider(day == null ? b.spaceId : b.spaceIdOn(day)))
        .valueOrNull;
    if (space == null) return const KsPage(title: '', children: [Loading()]);
    final parked =
        status == BookingStatus.checkedIn || status == BookingStatus.overstayed;
    final early = day == null ? null : b.earlyReturns[day];
    final t = Theme.of(context).textTheme;

    return KsPage(
      title: space.title,
      actions: [
        Center(child: StatusTag(status)),
        const SizedBox(width: 20),
      ],
      bottom: !b.mineAsDriver || day == null
          ? null
          : parked
          ? ActionButton(
              key: const ValueKey('checkout'),
              label: context.tr(
                'I have left the space',
                'मैंने जगह खाली कर दी',
              ),
              onPressed: () => _gate(context, ref, entering: false),
            )
          : ActionButton(
              key: const ValueKey('checkin'),
              label: context.tr('I have parked', 'मैंने पार्क कर दिया'),
              onPressed: Rules.canCheckIn(b, now)
                  ? () => _gate(context, ref, entering: true)
                  : null,
            ),
      children: [
        if (day != null) ...[
          if (early != null) _EarlyReturn(b, day, early, parked: parked),
          parked ? _Timer(b, day, now) : _EntryCode(b, day, now),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Fact(context.tr('Bay', 'बे'), space.bay, strong: true),
                Text(space.access),
                const SizedBox(height: 14),
                ActionButton(
                  outlined: true,
                  icon: Icons.directions_outlined,
                  label: context.tr('Get directions', 'रास्ता देखें'),
                  onPressed: () => _directions(context, space),
                ),
              ],
            ),
          ),
        ],
        if (day != null &&
            b.mineAsDriver &&
            ref.watch(onTimeProvider).valueOrNull == false)
          Panel(
            color: Ks.kerbSoft,
            child: Column(
              children: [
                Text(
                  context.tr(
                    'Reminders may come late on this phone. Allow alarms to get them on time and avoid late fees.',
                    'इस फ़ोन पर रिमाइंडर देर से आ सकते हैं। समय पर पाने और शुल्क से बचने के लिए अलार्म की अनुमति दें।',
                  ),
                ),
                const SizedBox(height: 12),
                ActionButton(
                  outlined: true,
                  icon: Icons.alarm,
                  label: context.tr('Allow alarms', 'अलार्म की अनुमति दें'),
                  onPressed: () async {
                    await ref.read(remindersProvider).askOnTime();
                    ref.invalidate(onTimeProvider);
                  },
                ),
              ],
            ),
          ),
        if (status == BookingStatus.disputed ||
            (parked && b.issues.any((i) => i.open)))
          Notice(
            context.tr(
              'Your report is being reviewed. We will update it here.',
              'आपकी शिकायत की जाँच चल रही है। अपडेट यहाँ मिलेगा।',
            ),
            icon: Icons.support_agent,
          ),
        if (status == BookingStatus.completed && b.mineAsDriver) _Rate(b),
        Heading(context.tr('Booking', 'बुकिंग')),
        Panel(
          child: Column(
            children: [
              Fact(context.tr('Booking number', 'बुकिंग नंबर'), b.id),
              Fact(context.tr('Vehicle', 'वाहन'), b.vehicleNumber),
              Fact(context.tr('Pass', 'पास'), context.pass(b.pass)),
              Fact(
                context.tr('Hours', 'समय'),
                context.hours(b.startMinute, b.endMinute),
              ),
              Fact(context.tr('Paid', 'चुकाया'), context.money(b.paid)),
              if (b.lateFees > 0)
                Fact(
                  context.tr('Late fees', 'देरी का शुल्क'),
                  context.money(b.lateFees),
                ),
              if (b.refund > 0)
                Fact(
                  context.tr('Refunded', 'वापस मिला'),
                  context.money(b.refund),
                ),
            ],
          ),
        ),
        Heading(context.tr('Days', 'दिन')),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final d in b.days)
              Tag(
                '${context.day(d)}${b.refundedDays.contains(d)
                    ? context.tr(' ·  refunded', ' ·  पैसा वापस')
                    : b.visits[d]?.checkOut != null
                    ? ' ·  ${context.tr('done', 'पूरा')}'
                    : b.movedDays.containsKey(d)
                    ? context.tr(' ·  moved', ' ·  बदली')
                    : ''}',
                color: d == day ? Ks.kerb : Colors.white,
                ink: b.refundedDays.contains(d) ? Ks.slate : null,
              ),
          ],
        ),
        if (b.issues.isNotEmpty) ...[
          Heading(context.tr('Your reports', 'आपकी शिकायतें')),
          for (final i in b.issues)
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.issue(i.type), style: t.titleSmall),
                  if (i.note.isNotEmpty) Text(i.note),
                  const SizedBox(height: 4),
                  Text(
                    '${context.date(i.createdAt)} ·  ${i.open ? context.tr('Being reviewed', 'जाँच चल रही है') : context.tr('Closed', 'बंद')}',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 20),
        if (b.mineAsDriver && b.cancelledAt == null)
          ActionButton(
            outlined: true,
            icon: Icons.flag_outlined,
            label: context.tr('Report a problem', 'समस्या बताएँ'),
            onPressed: () async => context.go('/home/booking/${b.id}/report'),
          ),
        if (b.mineAsDriver && day != null && !parked) ...[
          const SizedBox(height: 10),
          ActionButton(
            outlined: true,
            danger: true,
            label: context.tr('Cancel booking', 'बुकिंग रद्द करें'),
            onPressed: () => _cancel(context, ref),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  Future<void> _gate(
    BuildContext context,
    WidgetRef ref, {
    required bool entering,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _GateSheet(b, entering: entering),
  );
}

class _GateSheet extends ConsumerStatefulWidget {
  const _GateSheet(this.b, {required this.entering});
  final Booking b;
  final bool entering;

  @override
  ConsumerState<_GateSheet> createState() => _GateSheetState();
}

class _GateSheetState extends ConsumerState<_GateSheet> {
  List<String> _photos = const [];

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      20 + MediaQuery.paddingOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Heading(
          widget.entering
              ? context.tr(
                  'Photo of your parked car',
                  'पार्क की हुई गाड़ी की फ़ोटो',
                )
              : context.tr('Photo of the empty bay', 'खाली बे की फ़ोटो'),
          top: 0,
        ),
        Text(
          context.tr(
            'Optional, but it helps if there is a question later.',
            'ज़रूरी नहीं, पर बाद में सवाल उठने पर काम आती है।',
          ),
        ),
        const SizedBox(height: 14),
        PhotoField(
          photos: _photos,
          onChanged: (p) => setState(() => _photos = p),
        ),
        const SizedBox(height: 20),
        ActionButton(
          key: const ValueKey('gate'),
          label: widget.entering
              ? context.tr('Confirm parking', 'पार्किंग पक्की करें')
              : context.tr('Confirm exit', 'निकलना पक्का करें'),
          onPressed: () async {
            final repo = ref.read(bookingRepoProvider);
            if (widget.entering) {
              await repo.checkIn(widget.b.id, _photos);
              if (context.mounted) Navigator.pop(context);
            } else {
              final fee = await repo.checkOut(widget.b.id, _photos);
              if (!context.mounted) return;
              Navigator.pop(context);
              toast(
                context,
                fee == 0
                    ? context.tr(
                        'Thanks for leaving on time.',
                        'समय पर निकलने का शुक्रिया।',
                      )
                    : context.tr(
                        'Late fee: ${context.money(fee)}',
                        'देरी का शुल्क: ${context.money(fee)}',
                      ),
              );
            }
          },
        ),
      ],
    ),
  );
}

class _EntryCode extends StatelessWidget {
  const _EntryCode(this.b, this.day, this.now);
  final Booking b;
  final String day;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final code = Rules.entryCode(b.id, day);
    final t = Theme.of(context).textTheme;
    final start = atMinute(day, b.startMinute);
    return Panel(
      child: Column(
        children: [
          Text(
            '${context.day(day)}, ${context.hours(b.startMinute, b.endOn(day))}',
            style: t.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          QrImageView(
            data: 'KS1|${b.id}|$day|$code',
            size: 190,
            semanticsLabel: context.tr('Entry QR code', 'एंट्री QR कोड'),
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Ks.asphalt,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Ks.asphalt,
            ),
          ),
          const SizedBox(height: 8),
          Text(context.tr('Or tell the guard', 'या गार्ड को बताएँ')),
          Text(
            code,
            style: t.displaySmall!.copyWith(letterSpacing: 8),
            semanticsLabel: code.split('').join(' '),
          ),
          const SizedBox(height: 6),
          Text(
            start.isAfter(now)
                ? context.tr(
                    'Starts in ${context.span(start.difference(now))}. Works without internet.',
                    '${context.span(start.difference(now))} में शुरू। बिना इंटरनेट भी चलेगा।',
                  )
                : context.tr(
                    'You can enter now. Works without internet.',
                    'अब अंदर जा सकते हैं। बिना इंटरनेट भी चलेगा।',
                  ),
            style: t.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Timer extends ConsumerWidget {
  const _Timer(this.b, this.day, this.now);
  final Booking b;
  final String day;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final end = atMinute(day, b.endOn(day));
    final left = end.difference(now);
    final late = left.isNegative;
    final fee = Rules.lateFee(now.difference(end));
    final soon = !late && left <= const Duration(minutes: 60);
    final t = Theme.of(context).textTheme;
    final ink = late ? Colors.white : Ks.asphalt;
    return Column(
      children: [
        Panel(
          color: late
              ? Ks.stop
              : soon
              ? Ks.kerb
              : Ks.freeSoft,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  late
                      ? context.tr('Over by', 'समय से ऊपर')
                      : context.tr('Time left', 'बचा समय'),
                  style: t.titleSmall!.copyWith(color: ink),
                ),
                Text(
                  context.span(left),
                  style: t.displaySmall!.copyWith(color: ink),
                ),
                const SizedBox(height: 6),
                Text(
                  late
                      ? fee == 0
                            ? context.tr(
                                'Leave within 10 minutes to avoid a fee.',
                                'शुल्क से बचने के लिए 10 मिनट में निकलें।',
                              )
                            : context.tr(
                                'Late fee so far: ${context.money(fee)}. It rises every 15 minutes.',
                                'अब तक देरी का शुल्क: ${context.money(fee)}। हर 15 मिनट में बढ़ता है।',
                              )
                      : context.tr(
                          'Leave by ${context.clock(end)}. The owner needs the space back.',
                          '${context.clock(end)} तक निकलें। मालिक को जगह वापस चाहिए।',
                        ),
                  style: t.bodyMedium!.copyWith(color: ink),
                ),
              ],
            ),
          ),
        ),
        if (!late)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ActionButton(
              outlined: true,
              icon: Icons.more_time,
              label: context.tr('Stay 30 minutes longer', '30 मिनट और रुकें'),
              onPressed: () async {
                await ref.read(bookingRepoProvider).extend(b.id, 30);
                if (context.mounted) {
                  toast(
                    context,
                    context.tr(
                      '30 minutes added, free.',
                      '30 मिनट मुफ़्त जोड़े गए।',
                    ),
                  );
                }
              },
            ),
          ),
      ],
    );
  }
}

class _EarlyReturn extends ConsumerWidget {
  const _EarlyReturn(this.b, this.day, this.minute, {required this.parked});
  final Booking b;
  final String day;
  final int minute;
  final bool parked;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Panel(
    color: Ks.kerbSoft,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(
            'The owner is coming back early, at ${context.time(minute)}',
            'मालिक जल्दी, ${context.time(minute)} लौट रहे हैं',
          ),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          parked
              ? context.tr(
                  'Please move your car by then if you can. You will not be charged a late fee for the time you paid for.',
                  'हो सके तो तब तक गाड़ी हटा लें। चुकाए हुए समय पर देरी का शुल्क नहीं लगेगा।',
                )
              : context.tr(
                  'Keep the booking, move this day to a nearby space, or take a refund for the day.',
                  'बुकिंग रखें, इस दिन के लिए पास की दूसरी जगह लें, या उस दिन का पैसा वापस लें।',
                ),
        ),
        if (!parked && b.mineAsDriver) ...[
          const SizedBox(height: 14),
          ActionButton(
            outlined: true,
            label: context.tr('See other options', 'दूसरे विकल्प देखें'),
            onPressed: () =>
                showAlternatives(context, b.id, day, credit: false),
          ),
        ],
      ],
    ),
  );
}

/// Backup spaces, or a refund for one day.
Future<bool> showAlternatives(
  BuildContext context,
  String bookingId,
  String day, {
  required bool credit,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _Alternatives(bookingId, day, credit: credit),
    ) ??
    false;

class _Alternatives extends ConsumerStatefulWidget {
  const _Alternatives(this.id, this.day, {required this.credit});
  final String id;
  final String day;
  final bool credit;

  @override
  ConsumerState<_Alternatives> createState() => _AlternativesState();
}

class _AlternativesState extends ConsumerState<_Alternatives> {
  late Future<List<SpaceResult>> _backups = _load();

  Future<List<SpaceResult>> _load() =>
      ref.read(bookingRepoProvider).backups(widget.id, widget.day);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Heading(
            context.tr(
              'Another space for ${context.day(widget.day)}',
              '${context.day(widget.day)} के लिए दूसरी जगह',
            ),
            top: 0,
          ),
          FutureBuilder(
            future: _backups,
            builder: (context, snap) {
              if (snap.hasError) {
                return ErrorView(
                  snap.error!,
                  () => setState(() => _backups = _load()),
                );
              }
              if (!snap.hasData) return const Loading();
              if (snap.data!.isEmpty) {
                return Text(
                  context.tr(
                    'No other space nearby is free at that time.',
                    'उस समय पास में कोई और जगह खाली नहीं है।',
                  ),
                );
              }
              return Column(
                children: [
                  for (final r in snap.data!)
                    Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.space.title, style: t.titleMedium),
                          Text(
                            context.tr(
                              '${r.walkMinutes} min away ·  no extra cost',
                              '${r.walkMinutes} मिनट दूर ·  कोई अतिरिक्त पैसा नहीं',
                            ),
                          ),
                          const SizedBox(height: 10),
                          ActionButton(
                            label: context.tr('Move here', 'यहाँ बदलें'),
                            onPressed: () async {
                              await ref
                                  .read(bookingRepoProvider)
                                  .moveDay(widget.id, widget.day, r.space.id);
                              if (context.mounted) Navigator.pop(context, true);
                            },
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          ActionButton(
            outlined: true,
            label: widget.credit
                ? context.tr(
                    'Refund the day and add ₹50 credit',
                    'दिन का पैसा वापस और ₹50 क्रेडिट लें',
                  )
                : context.tr('Refund this day', 'इस दिन का पैसा वापस लें'),
            onPressed: () async {
              final amount = await ref
                  .read(bookingRepoProvider)
                  .refundDay(widget.id, widget.day, credit: widget.credit);
              if (!context.mounted) return;
              Navigator.pop(context, true);
              toast(
                context,
                context.tr(
                  '${context.money(amount)} refunded',
                  '${context.money(amount)} वापस किए गए',
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Rate extends ConsumerWidget {
  const _Rate(this.b);
  final Booking b;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Panel(
    child: Column(
      children: [
        Text(
          b.rating == 0
              ? context.tr('How was the space?', 'जगह कैसी थी?')
              : context.tr('Thanks for your rating', 'रेटिंग के लिए शुक्रिया'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        FittedBox(
          child: Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  iconSize: 34,
                  tooltip: context.tr('$i out of 5', '5 में से $i'),
                  onPressed: () => guard(
                    context,
                    () => ref.read(bookingRepoProvider).rate(b.id, i),
                  ),
                  icon: Icon(
                    i <= b.rating ? Icons.star : Icons.star_border,
                    color: i <= b.rating ? Ks.kerb : Ks.slate,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
