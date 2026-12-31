import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/rules.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import 'booking_screen.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen(this.id, {super.key});
  final String id;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  final _note = TextEditingController();
  IssueType _type = IssueType.blocked;
  List<String> _photos = const [];

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = ref.watch(bookingProvider(widget.id)).valueOrNull;
    final now = ref.watch(nowProvider);
    final day = b == null ? null : Rules.currentDay(b, now);
    final canMove =
        b != null &&
        day != null &&
        b.visits[day] == null &&
        _type == IssueType.blocked;
    void back() => context.go('/home/booking/${widget.id}');
    return KsPage(
      title: context.tr('Report a problem', 'समस्या बताएँ'),
      bottom: canMove
          ? ActionButton(
              key: const ValueKey('blocked'),
              label: context.tr(
                'Get another space or a refund',
                'दूसरी जगह या पैसा वापस लें',
              ),
              onPressed: () async {
                if (await showAlternatives(context, b.id, day, credit: true) &&
                    context.mounted) {
                  back();
                }
              },
            )
          : ActionButton(
              label: context.tr('Send report', 'शिकायत भेजें'),
              onPressed: b == null
                  ? null
                  : () async {
                      await ref
                          .read(bookingRepoProvider)
                          .report(
                            b.id,
                            Issue(
                              type: _type,
                              note: _note.text.trim(),
                              createdAt: now,
                              photos: _photos,
                            ),
                          );
                      if (context.mounted) back();
                    },
            ),
      children: [
        RadioGroup<IssueType>(
          groupValue: _type,
          onChanged: (v) => setState(() => _type = v!),
          child: Column(
            children: [
              for (final i in IssueType.values)
                RadioListTile<IssueType>(
                  contentPadding: EdgeInsets.zero,
                  value: i,
                  title: Text(context.issue(i)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (canMove)
          Notice(
            context.tr(
              'Sorry about that. You can move to a nearby space at no extra cost, or get this day refunded with ₹50 credit.',
              'माफ़ कीजिए। आप बिना अतिरिक्त पैसे पास की जगह ले सकते हैं, या इस दिन का पैसा और ₹50 क्रेडिट ले सकते हैं।',
            ),
          )
        else ...[
          TextField(
            controller: _note,
            minLines: 3,
            maxLines: 6,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
            decoration: InputDecoration(
              labelText: context.tr('What happened?', 'क्या हुआ?'),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          PhotoField(
            photos: _photos,
            onChanged: (p) => setState(() => _photos = p),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr(
              'In an emergency, call 112 first.',
              'आपात स्थिति में पहले 112 पर कॉल करें।',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
