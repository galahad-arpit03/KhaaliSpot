import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/rules.dart';
import '../../data/repositories.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// Lets a tester reach every state without waiting for real time to pass.
class PreviewScreen extends ConsumerWidget {
  const PreviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revisionProvider);
    final store = ref.watch(storeProvider);
    final now = ref.watch(nowProvider);
    final next = [
      for (final b in store.bookings)
        if (Rules.currentDay(b, now) case final day?) (b, day),
    ]..sort((a, b) => a.$2.compareTo(b.$2));

    Future<void> jump(DateTime to) =>
        store.commit(() => store.clockOffset = to.difference(DateTime.now()));

    Widget jumpTo(
      String key,
      String label,
      DateTime Function(Booking, String) at,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ActionButton(
        key: ValueKey(key),
        outlined: true,
        label: label,
        onPressed: next.isEmpty
            ? null
            : () => jump(at(next.first.$1, next.first.$2)),
      ),
    );

    return KsPage(
      title: context.tr('Preview tools', 'प्रीव्यू टूल'),
      children: [
        Text(
          context.tr(
            'Move the app’s clock to try check-in, reminders and late fees. This does not change your phone’s time.',
            'एंट्री, रिमाइंडर और देरी का शुल्क आज़माने के लिए ऐप की घड़ी बदलें। इससे फ़ोन का समय नहीं बदलता।',
          ),
        ),
        Heading(
          context.tr(
            'App time: ${context.date(now)}, ${context.clock(now)}',
            'ऐप का समय: ${context.date(now)}, ${context.clock(now)}',
          ),
        ),
        if (next.isEmpty)
          Notice(
            context.tr(
              'Make a booking first. Then you can jump to its start or end.',
              'पहले बुकिंग करें। फिर उसकी शुरुआत या अंत पर जा सकते हैं।',
            ),
          ),
        jumpTo(
          'jump-start',
          context.tr('When parking starts', 'पार्किंग शुरू होने पर'),
          (b, d) => atMinute(d, b.startMinute + 1),
        ),
        jumpTo(
          'jump-soon',
          context.tr('15 minutes before the end', 'खत्म होने से 15 मिनट पहले'),
          (b, d) => atMinute(d, b.endOn(d) - 15),
        ),
        jumpTo(
          'jump-late',
          context.tr('30 minutes too late', '30 मिनट देर होने पर'),
          (b, d) => atMinute(d, b.endOn(d) + 30),
        ),
        ActionButton(
          outlined: true,
          label: context.tr('Back to real time', 'असली समय पर लौटें'),
          onPressed: () =>
              store.commit(() => store.clockOffset = Duration.zero),
        ),
        Heading(context.tr('Next payment', 'अगला भुगतान'), top: 24),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (value, label) in [
              (null, context.tr('Works', 'सफल')),
              (Failure.paymentFailed, context.tr('Fails', 'असफल')),
              (Failure.paymentPending, context.tr('Stays pending', 'अटका रहे')),
            ])
              ChoiceChip(
                label: Text(label),
                selected: store.nextPayment == value,
                onSelected: (_) {
                  store
                    ..nextPayment = value
                    ..notify();
                },
              ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            context.tr('Act as if there is no internet', 'जैसे इंटरनेट न हो'),
          ),
          value: store.offline,
          onChanged: (v) {
            store
              ..offline = v
              ..notify();
          },
        ),
        if (store.bookings.any((b) => b.issues.any((i) => i.open)))
          ActionButton(
            outlined: true,
            label: context.tr('Close open reports', 'खुली शिकायतें बंद करें'),
            onPressed: () async {
              for (final b in store.bookings) {
                if (b.issues.any((i) => i.open)) {
                  await ref.read(bookingRepoProvider).resolveIssues(b.id);
                }
              }
            },
          ),
      ],
    );
  }
}
