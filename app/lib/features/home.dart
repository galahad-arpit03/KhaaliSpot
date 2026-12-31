import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/providers.dart';
import '../models/models.dart';
import 'driver/search_tab.dart';
import 'owner/owner_tabs.dart';
import 'profile/profile_tab.dart';
import 'trip/bookings_tab.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final driver = ref.watch(roleProvider) == Role.driver;
    final tab = ref.watch(tabProvider);
    final items = driver
        ? [
            (Icons.search, context.tr('Find', 'खोजें'), const SearchTab()),
            (
              Icons.confirmation_number_outlined,
              context.tr('Bookings', 'बुकिंग'),
              const BookingsTab(),
            ),
            (
              Icons.person_outline,
              context.tr('Profile', 'प्रोफ़ाइल'),
              const ProfileTab(),
            ),
          ]
        : [
            (
              Icons.local_parking,
              context.tr('Spaces', 'जगहें'),
              const SpacesTab(),
            ),
            (
              Icons.event_available_outlined,
              context.tr('Bookings', 'बुकिंग'),
              const OwnerBookingsTab(),
            ),
            (
              Icons.account_balance_wallet_outlined,
              context.tr('Earnings', 'कमाई'),
              const EarningsTab(),
            ),
            (
              Icons.person_outline,
              context.tr('Profile', 'प्रोफ़ाइल'),
              const ProfileTab(),
            ),
          ];
    final index = tab.clamp(0, items.length - 1);
    void select(int i) => ref.read(tabProvider.notifier).state = i;
    final body = KeyedSubtree(
      key: ValueKey('$driver$index'),
      child: items[index].$3,
    );

    if (MediaQuery.sizeOf(context).width >= 840) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: select,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final (icon, label, _) in items)
                    NavigationRailDestination(
                      icon: Icon(icon),
                      label: Text(label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(bottom: false, child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: select,
        destinations: [
          for (final (icon, label, _) in items)
            NavigationDestination(icon: Icon(icon), label: label),
        ],
      ),
    );
  }
}

/// Scrolling tab body with a large title, centred on wide screens.
class TabBody extends StatelessWidget {
  const TabBody({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
  });
  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = ((box.maxWidth - 640) / 2).clamp(20.0, double.infinity);
      return ListView(
        padding: EdgeInsets.fromLTRB(side, 20, side, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      );
    },
  );
}
