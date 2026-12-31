import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../widgets/common.dart';

class VerifyScreen extends ConsumerWidget {
  const VerifyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verified = ref.watch(userProvider)?.verified ?? false;
    return KsPage(
      title: context.tr('Verify your identity', 'पहचान की जाँच'),
      children: [
        Notice(
          context.tr(
            'Do not enter a real ID. This preview shows how the step will feel and collects nothing.',
            'असली पहचान पत्र न डालें। यह प्रीव्यू सिर्फ़ तरीका दिखाता है और कुछ नहीं लेता।',
          ),
          icon: Icons.privacy_tip_outlined,
        ),
        Text(
          context.tr(
            'In the live app you will need a driving licence and your vehicle’s registration certificate. Owners will need proof that they may rent out the space.',
            'असली ऐप में ड्राइविंग लाइसेंस और वाहन का RC लगेगा। मालिकों को जगह किराए पर देने की अनुमति का सबूत देना होगा।',
          ),
        ),
        const SizedBox(height: 20),
        ActionButton(
          label: verified
              ? context.tr('Sample document accepted', 'नमूना दस्तावेज़ मंज़ूर')
              : context.tr('Use a sample document', 'नमूना दस्तावेज़ लगाएँ'),
          icon: verified ? Icons.check : null,
          onPressed: verified
              ? null
              : () => ref.read(authRepoProvider).updateProfile(verified: true),
        ),
      ],
    );
  }
}
