import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/rules.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// Days the current search would book in [space]. Empty when it is not free.
List<String> daysFor(WidgetRef ref, Space space) {
  ref.watch(revisionProvider);
  final q = ref.watch(queryProvider);
  final store = ref.watch(storeProvider);
  if (space.startMinute > q.startMinute || space.endMinute < q.endMinute) {
    return const [];
  }
  return Rules.passDays(
    space: space,
    pass: q.pass,
    from: q.day,
    now: store.now(),
    endMinute: q.endMinute,
    bookings: store.bookings,
  );
}

class SpaceScreen extends ConsumerWidget {
  const SpaceScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(spaceProvider(id));
    final q = ref.watch(queryProvider);
    final t = Theme.of(context).textTheme;
    return async.when(
      loading: () => const KsPage(title: '', children: [Loading()]),
      error: (e, _) => KsPage(
        title: '',
        children: [ErrorView(e, () => ref.invalidate(spaceProvider(id)))],
      ),
      data: (s) {
        final days = daysFor(ref, s);
        final fits = Rules.fits(q.size, s.maxSize);
        final walk = Rules.walkMinutes(q.place.lat, q.place.lng, s.lat, s.lng);
        return KsPage(
          title: s.title,
          bottom: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.money(s.pricePerDay * Rules.daysIn(q.pass)),
                      style: t.headlineSmall,
                    ),
                    Text(context.pass(q.pass), style: t.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                key: const ValueKey('book'),
                onPressed: s.mine || days.isEmpty || !fits
                    ? null
                    : () => context.go('/home/space/$id/checkout'),
                child: Text(context.tr('Book', 'बुक करें')),
              ),
            ],
          ),
          children: [
            SizedBox(height: 190, child: SpaceImage(s)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Tag(context.spaceType(s.type), color: Colors.white),
                Tag(
                  context.tr(
                    'Fits up to ${context.vehicleSize(s.maxSize)}',
                    '${context.vehicleSize(s.maxSize)} तक',
                  ),
                  color: Colors.white,
                ),
                Tag(
                  s.covered
                      ? context.tr('Covered', 'ढकी हुई')
                      : context.tr('Open air', 'खुली जगह'),
                  color: Colors.white,
                ),
                if (s.ratingCount > 0)
                  Tag(
                    '★ ${s.rating.toStringAsFixed(1)} (${s.ratingCount})',
                    color: Colors.white,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (s.mine)
              Notice(
                context.tr(
                  'This is your own space, so you cannot book it.',
                  'यह आपकी अपनी जगह है, इसलिए आप इसे बुक नहीं कर सकते।',
                ),
              )
            else if (!fits)
              Notice(
                context.tr(
                  'Your vehicle is too large for this space.',
                  'आपका वाहन इस जगह के लिए बड़ा है।',
                ),
                color: Ks.stopSoft,
              )
            else if (days.isEmpty)
              Notice(
                context.tr(
                  'Not free for the days and hours you chose. Go back and change your search.',
                  'चुने हुए दिन और समय पर खाली नहीं है। वापस जाकर खोज बदलें।',
                ),
                color: Ks.stopSoft,
              ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                      'Free ${context.hours(s.startMinute, s.endMinute)}',
                      '${context.hours(s.startMinute, s.endMinute)} खाली',
                    ),
                    style: t.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  HoursBar(
                    start: s.startMinute,
                    end: s.endMinute,
                    ownerBack: s.returnMinute,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.tr(
                      'The owner returns at ${context.time(s.returnMinute)}. The last 30 minutes are kept clear.',
                      'मालिक ${context.time(s.returnMinute)} लौटते हैं। आखिरी 30 मिनट खाली रखे जाते हैं।',
                    ),
                    style: t.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  WeekdayRow(s.weekdays),
                ],
              ),
            ),
            Heading(context.tr('Location', 'जगह')),
            Text(
              context.tr(
                'About $walk min walk to ${q.place.name}. You get the exact bay after booking.',
                '${q.place.name} तक करीब $walk मिनट पैदल। सही बे बुकिंग के बाद दिखेगा।',
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 190,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Ks.radius),
                child: _ApproximateMap(s),
              ),
            ),
            Heading(context.tr('Good to know', 'ध्यान रखें')),
            Text(
              context.tr(
                '• Only the vehicle on your booking can enter.\n'
                    '• After a 10-minute grace, late fees start at ₹50 and rise every 15 minutes.\n'
                    '• Cancel 12 hours ahead for a full refund, or later for half.',
                '• सिर्फ़ बुकिंग वाला वाहन अंदर आ सकता है।\n'
                    '• 10 मिनट की छूट के बाद देरी का शुल्क ₹50 से शुरू होकर हर 15 मिनट में बढ़ता है।\n'
                    '• 12 घंटे पहले रद्द करने पर पूरा पैसा, बाद में आधा पैसा वापस।',
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

class WeekdayRow extends StatelessWidget {
  const WeekdayRow(this.days, {super.key});
  final Set<int> days;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (var i = 1; i <= 7; i++)
        Tag(
          context.weekdayLetters[i - 1],
          color: days.contains(i) ? Ks.freeSoft : Ks.ground,
          ink: days.contains(i) ? Ks.free : const Color(0xFF6B7772),
        ),
    ],
  );
}

class _ApproximateMap extends StatelessWidget {
  const _ApproximateMap(this.space);
  final Space space;

  @override
  Widget build(BuildContext context) {
    // Rounded to about 100 metres so the exact address stays private.
    final centre = LatLng(
      (space.lat * 1000).round() / 1000,
      (space.lng * 1000).round() / 1000,
    );
    return FlutterMap(
      options: MapOptions(
        initialCenter: centre,
        initialZoom: 15,
        backgroundColor: Ks.ground,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.khaalispot.app',
        ),
        CircleLayer(
          circles: [
            CircleMarker(
              point: centre,
              radius: 160,
              useRadiusInMeter: true,
              color: Ks.kerb.withValues(alpha: .35),
              borderColor: Ks.asphalt,
              borderStrokeWidth: 2,
            ),
          ],
        ),
        SimpleAttributionLayer.singleLink(
          text: '© OpenStreetMap contributors',
          onTap: () =>
              launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
        ),
      ],
    );
  }
}
