import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n.dart';
import '../../widgets/common.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        context.tr(
          'Someone is parked in my space',
          'मेरी जगह पर किसी की गाड़ी है',
        ),
        context.tr(
          'Open the booking and choose Report a problem. You can move to a nearby space or get the day refunded.',
          'बुकिंग खोलें और “समस्या बताएँ” चुनें। पास की जगह लें या उस दिन का पैसा वापस पाएँ।',
        ),
      ),
      (
        context.tr('I am running late', 'मुझे देर हो रही है'),
        context.tr(
          'Extend from the booking if the owner’s hours allow it. Otherwise you have 10 minutes of grace before late fees start.',
          'मालिक के समय में जगह हो तो बुकिंग से समय बढ़ाएँ। नहीं तो 10 मिनट की छूट के बाद शुल्क लगेगा।',
        ),
      ),
      (
        context.tr(
          'Can I rent out a society parking bay?',
          'क्या सोसाइटी की पार्किंग किराए पर दे सकते हैं?',
        ),
        context.tr(
          'Only with your society’s written approval. Rules differ between societies and states.',
          'सिर्फ़ सोसाइटी की लिखित मंज़ूरी के साथ। नियम हर सोसाइटी और राज्य में अलग हैं।',
        ),
      ),
      (
        context.tr('Is my data safe?', 'क्या मेरा डेटा सुरक्षित है?'),
        context.tr(
          'The preview keeps what you enter on this device. Map images are loaded from OpenStreetMap.',
          'प्रीव्यू आपकी जानकारी इसी डिवाइस पर रखता है। नक्शे OpenStreetMap से आते हैं।',
        ),
      ),
    ];
    return KsPage(
      title: context.tr('Help', 'मदद'),
      children: [
        for (final (q, a) in items)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(q, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(a),
              ],
            ),
          ),
        ActionButton(
          outlined: true,
          icon: Icons.open_in_new,
          label: context.tr('Contact us', 'संपर्क करें'),
          onPressed: () async {
            await launchUrl(
              Uri.parse(
                'https://galahad-arpit03.github.io/KhaaliSpot/contact.html',
              ),
              mode: LaunchMode.externalApplication,
            );
          },
        ),
      ],
    );
  }
}
