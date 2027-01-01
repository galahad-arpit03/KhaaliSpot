import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../auth/auth_screens.dart' show LanguageToggle;
import '../home.dart';

class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider);
    if (user == null) return const Loading();
    final vehicles = ref.watch(vehiclesProvider);
    final driver = ref.watch(roleProvider) == Role.driver;
    final t = Theme.of(context).textTheme;
    Widget link(IconData icon, String label, String path) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(path),
    );

    return TabBody(
      title: user.name,
      trailing: const LanguageToggle(),
      children: [
        Text('+91 ${user.phone}'),
        const SizedBox(height: 16),
        Panel(
          color: Ks.asphalt,
          onTap: () => ref
              .read(roleProvider.notifier)
              .set(driver ? Role.owner : Role.driver),
          child: Row(
            children: [
              Icon(
                driver ? Icons.local_parking : Icons.directions_car_outlined,
                color: Ks.kerb,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  driver
                      ? context.tr(
                          'Switch to renting out a space',
                          'जगह किराए पर देने पर जाएँ',
                        )
                      : context.tr(
                          'Switch to finding parking',
                          'पार्किंग खोजने पर जाएँ',
                        ),
                  style: t.titleMedium!.copyWith(color: Ks.paint),
                ),
              ),
              const Icon(Icons.swap_horiz, color: Ks.paint),
            ],
          ),
        ),
        if (user.credit > 0)
          Panel(
            child: Fact(
              context.tr(
                'Credit for your next booking',
                'अगली बुकिंग के लिए क्रेडिट',
              ),
              context.money(user.credit),
              strong: true,
            ),
          ),
        Heading(context.tr('Vehicles', 'वाहन')),
        for (final v in vehicles)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.directions_car_outlined),
            title: Text(v.number, style: t.titleMedium),
            subtitle: Text(context.vehicleSize(v.size)),
            trailing: IconButton(
              tooltip: context.tr('Remove ${v.number}', '${v.number} हटाएँ'),
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final yes = await confirm(
                  context,
                  title: context.tr(
                    'Remove ${v.number}?',
                    '${v.number} हटाएँ?',
                  ),
                  body: context.tr(
                    'Existing bookings stay as they are.',
                    'पहले की बुकिंग वैसी ही रहेंगी।',
                  ),
                  yes: context.tr('Remove', 'हटाएँ'),
                  danger: true,
                );
                if (yes && context.mounted) {
                  await guard(
                    context,
                    () => ref.read(authRepoProvider).removeVehicle(v.id),
                  );
                }
              },
            ),
          ),
        link(
          Icons.add,
          context.tr('Add vehicle', 'वाहन जोड़ें'),
          '/home/vehicle',
        ),
        Heading(context.tr('Account', 'खाता')),
        link(
          user.verified ? Icons.verified_user_outlined : Icons.badge_outlined,
          user.verified
              ? context.tr(
                  'Verified with a sample document',
                  'नमूना दस्तावेज़ से जाँच हुई',
                )
              : context.tr('Verify your identity', 'अपनी पहचान की जाँच कराएँ'),
          '/home/verify',
        ),
        link(Icons.help_outline, context.tr('Help', 'मदद'), '/home/help'),
        link(
          Icons.science_outlined,
          context.tr('Preview tools', 'प्रीव्यू टूल'),
          '/home/preview',
        ),
        const SizedBox(height: 16),
        ActionButton(
          outlined: true,
          danger: true,
          label: context.tr('Sign out', 'साइन आउट'),
          onPressed: () async {
            final yes = await confirm(
              context,
              title: context.tr('Sign out?', 'साइन आउट करें?'),
              body: context.tr(
                'This clears the preview data, bookings and photos saved on this device.',
                'इससे इस डिवाइस पर सेव प्रीव्यू डेटा, बुकिंग और फ़ोटो हट जाएँगे।',
              ),
              yes: context.tr('Sign out', 'साइन आउट'),
              danger: true,
            );
            if (yes) await ref.read(authRepoProvider).signOut();
          },
        ),
        const SizedBox(height: 16),
        Text(
          context.tr('KhaaliSpot preview 1.0.1', 'KhaaliSpot प्रीव्यू 1.0.1'),
          style: t.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
