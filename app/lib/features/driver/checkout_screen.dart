import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/reminders.dart';
import '../../core/rules.dart';
import '../../core/theme.dart';
import '../../data/repositories.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import 'space_screen.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen(this.id, {super.key});
  final String id;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  PaymentMethod _method = PaymentMethod.upi;
  String? _vehicleId;

  Future<void> _pay(Space space, Vehicle vehicle, List<String> days) async {
    final q = ref.read(queryProvider);
    try {
      final booking = await ref
          .read(bookingRepoProvider)
          .create(
            space: space,
            vehicle: vehicle,
            pass: q.pass,
            days: days,
            startMinute: q.startMinute,
            endMinute: q.endMinute,
            method: _method,
          );
      if (!mounted) return;
      ref.read(tabProvider.notifier).state = 1;
      context.go('/home/booking/${booking.id}');
      toast(
        context,
        context.tr(
          'Booked. Your entry code is ready.',
          'बुक हो गया। आपका एंट्री कोड तैयार है।',
        ),
      );
      await ref.read(remindersProvider).askPermission();
    } on AppException catch (e) {
      if (!mounted) return;
      final pending = e.failure == Failure.paymentPending;
      if (!pending && e.failure != Failure.paymentFailed) rethrow;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(
            pending
                ? c.tr('Payment is pending', 'भुगतान अटका है')
                : c.tr('Payment failed', 'भुगतान नहीं हुआ'),
          ),
          content: Text(
            '${c.failure(e)} ${pending ? c.tr('Your space is not booked until it clears. You will not be charged twice.', 'पुष्टि होने तक जगह बुक नहीं होगी। पैसा दो बार नहीं कटेगा।') : c.tr('Try again or use another method.', 'फिर कोशिश करें या दूसरा तरीका चुनें।')}',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(c),
              child: Text(c.tr('Back to checkout', 'भुगतान पर वापस')),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final space = ref.watch(spaceProvider(widget.id)).valueOrNull;
    final title = context.tr('Review and pay', 'जाँचें और भुगतान करें');
    if (space == null) return KsPage(title: title, children: const [Loading()]);

    final q = ref.watch(queryProvider);
    final days = daysFor(ref, space);
    final vehicles = ref
        .watch(vehiclesProvider)
        .where((v) => Rules.fits(v.size, space.maxSize))
        .toList();
    final vehicle =
        vehicles.where((v) => v.id == _vehicleId).firstOrNull ??
        vehicles.firstOrNull;
    final subtotal = space.pricePerDay * days.length;
    final credit = math.min(ref.watch(userProvider)?.credit ?? 0, subtotal);
    final t = Theme.of(context).textTheme;

    return KsPage(
      title: title,
      bottom: ActionButton(
        key: const ValueKey('pay'),
        label: context.tr(
          'Pay ${context.money(subtotal - credit)}',
          '${context.money(subtotal - credit)} चुकाएँ',
        ),
        onPressed: days.isEmpty || vehicle == null || space.mine
            ? null
            : () => _pay(space, vehicle, days),
      ),
      children: [
        if (days.isEmpty)
          Notice(
            context.tr(
              'This space is no longer free for your dates.',
              'यह जगह अब आपकी तारीखों पर खाली नहीं है।',
            ),
            color: Ks.stopSoft,
          )
        else
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(space.title, style: t.titleLarge),
                const SizedBox(height: 8),
                Fact(context.tr('Pass', 'पास'), context.pass(q.pass)),
                Fact(
                  context.tr('Hours', 'समय'),
                  context.hours(q.startMinute, q.endMinute),
                ),
                Fact(
                  days.length == 1
                      ? context.tr('Date', 'तारीख')
                      : context.tr('Dates', 'तारीखें'),
                  days.length == 1
                      ? context.day(days.first)
                      : '${context.day(days.first)} – ${context.day(days.last)}',
                ),
                if (days.length > 1)
                  Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(
                        context.tr(
                          'See all ${days.length} days',
                          'सभी ${days.length} दिन देखें',
                        ),
                        style: t.titleSmall,
                      ),
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [for (final d in days) Tag(context.day(d))],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        Heading(context.tr('Vehicle', 'वाहन')),
        if (vehicles.isEmpty)
          Notice(
            context.tr(
              'Add a vehicle that fits this space to continue.',
              'आगे बढ़ने के लिए इस जगह में आने वाला वाहन जोड़ें।',
            ),
          ),
        RadioGroup<String>(
          groupValue: vehicle?.id,
          onChanged: (v) => setState(() => _vehicleId = v),
          child: Column(
            children: [
              for (final v in vehicles)
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: v.id,
                  title: Text(v.number, style: t.titleMedium),
                  subtitle: Text(context.vehicleSize(v.size)),
                ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.push('/home/vehicle'),
            icon: const Icon(Icons.add),
            label: Text(context.tr('Add vehicle', 'वाहन जोड़ें')),
          ),
        ),
        Heading(context.tr('Pay with', 'भुगतान का तरीका')),
        RadioGroup<PaymentMethod>(
          groupValue: _method,
          onChanged: (v) => setState(() => _method = v!),
          child: Column(
            children: [
              const RadioListTile<PaymentMethod>(
                contentPadding: EdgeInsets.zero,
                value: PaymentMethod.upi,
                title: Text('UPI'),
              ),
              RadioListTile<PaymentMethod>(
                contentPadding: EdgeInsets.zero,
                value: PaymentMethod.card,
                title: Text(
                  context.tr('Debit or credit card', 'डेबिट या क्रेडिट कार्ड'),
                ),
              ),
            ],
          ),
        ),
        Notice(
          context.tr(
            'Preview payment. No money will be taken.',
            'प्रीव्यू भुगतान। कोई पैसा नहीं कटेगा।',
          ),
        ),
        const SizedBox(height: 4),
        Fact(
          context.tr(
            '${context.money(space.pricePerDay)} × ${days.length} days',
            '${context.money(space.pricePerDay)} × ${days.length} दिन',
          ),
          context.money(subtotal),
        ),
        if (credit > 0)
          Fact(
            context.tr('Your credit', 'आपका क्रेडिट'),
            '−${context.money(credit)}',
          ),
        const Divider(),
        Fact(
          context.tr('Total', 'कुल'),
          context.money(subtotal - credit),
          strong: true,
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(
            'Full refund for days cancelled 12+ hours ahead. Half after that.',
            '12 घंटे से पहले रद्द किए दिनों का पूरा पैसा वापस। उसके बाद आधा।',
          ),
          style: t.bodySmall,
        ),
      ],
    );
  }
}
