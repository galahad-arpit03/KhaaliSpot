import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n.dart';
import '../../core/places.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

final mapViewProvider = StateProvider<bool>((_) => false);

class SearchTab extends ConsumerWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(resultsProvider);
    final showMap = ref.watch(mapViewProvider);
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final map = _MapView(results.valueOrNull ?? const []);
        final list = _List(results: results, wide: wide);
        if (wide) {
          return Row(
            children: [
              SizedBox(width: 440, child: list),
              Expanded(child: map),
            ],
          );
        }
        if (!showMap) return list;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      ref.watch(queryProvider).place.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const _ViewToggle(),
                ],
              ),
            ),
            Expanded(child: map),
          ],
        );
      },
    );
  }
}

class _ViewToggle extends ConsumerWidget {
  const _ViewToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final map = ref.watch(mapViewProvider);
    return OutlinedButton.icon(
      onPressed: () => ref.read(mapViewProvider.notifier).state = !map,
      icon: Icon(map ? Icons.view_agenda_outlined : Icons.map_outlined),
      label: Text(
        map ? context.tr('List', 'सूची') : context.tr('Map', 'नक्शा'),
      ),
    );
  }
}

class _List extends ConsumerWidget {
  const _List({required this.results, required this.wide});
  final AsyncValue<List<SpaceResult>> results;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(queryProvider);
    final t = Theme.of(context).textTheme;
    final side = wide
        ? 20.0
        : ((MediaQuery.sizeOf(context).width - 640) / 2).clamp(20.0, 400.0);
    return ListView(
      padding: EdgeInsets.fromLTRB(side, 20, side, 32),
      children: [
        Semantics(
          header: true,
          child: Text(
            context.tr('Where are you headed?', 'कहाँ जाना है?'),
            style: t.headlineMedium,
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          onTap: () => pickPlace(context, ref),
          child: Row(
            children: [
              const Icon(Icons.place_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.place.name, style: t.titleMedium),
                    if (q.place.city.isNotEmpty)
                      Text(q.place.city, style: t.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.expand_more),
            ],
          ),
        ),
        Panel(
          onTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => const FilterSheet(),
          ),
          child: Row(
            children: [
              const Icon(Icons.schedule),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.hours(q.startMinute, q.endMinute),
                      style: t.titleMedium,
                    ),
                    Text(
                      '${context.pass(q.pass)} ·  ${context.tr('from ${context.date(q.day)}', '${context.date(q.day)} से')} ·  ${context.vehicleSize(q.size)}',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.tune),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                results.valueOrNull == null || results.isLoading
                    ? context.tr('Looking nearby…', 'आसपास खोज रहे हैं…')
                    : context.tr(
                        '${results.value!.length} free spaces',
                        '${results.value!.length} खाली जगहें',
                      ),
                style: t.titleMedium,
              ),
            ),
            if (!wide) const _ViewToggle(),
          ],
        ),
        const SizedBox(height: 12),
        ...results.when(
          skipLoadingOnReload: false,
          loading: () => const [Loading()],
          error: (e, _) => [
            ErrorView(e, () => ref.invalidate(resultsProvider)),
          ],
          data: (items) => items.isEmpty
              ? [
                  EmptyView(
                    title: context.tr(
                      'No space fits all of that',
                      'इन शर्तों पर जगह नहीं मिली',
                    ),
                    body: context.tr(
                      'Try shorter hours, a longer walk or a higher price.',
                      'कम घंटे, थोड़ी ज़्यादा दूरी या ज़्यादा कीमत चुनकर देखें।',
                    ),
                    action: context.tr('Change search', 'खोज बदलें'),
                    onAction: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => const FilterSheet(),
                    ),
                  ),
                ]
              : [for (final r in items) ResultCard(r)],
        ),
      ],
    );
  }
}

class ResultCard extends StatelessWidget {
  const ResultCard(this.result, {super.key});
  final SpaceResult result;

  @override
  Widget build(BuildContext context) {
    final s = result.space;
    final t = Theme.of(context).textTheme;
    return Panel(
      padding: EdgeInsets.zero,
      onTap: () => context.go('/home/space/${s.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 112, child: SpaceImage(s, radius: 0)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(s.title, style: t.titleMedium),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Text(
                        context.tr(
                          '${context.money(s.pricePerDay)} a day',
                          '${context.money(s.pricePerDay)} / दिन',
                        ),
                        textAlign: TextAlign.end,
                        style: t.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    context.tr(
                      '${result.walkMinutes} min walk',
                      '${result.walkMinutes} मिनट पैदल',
                    ),
                    context.spaceType(s.type),
                    if (s.covered) context.tr('Covered', 'ढकी हुई'),
                    if (s.ratingCount > 0) '★ ${s.rating.toStringAsFixed(1)}',
                  ].join(' ·  '),
                  style: t.bodySmall,
                ),
                const SizedBox(height: 12),
                HoursBar(start: s.startMinute, end: s.endMinute),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'Free ${context.hours(s.startMinute, s.endMinute)}',
                    '${context.hours(s.startMinute, s.endMinute)} खाली',
                  ),
                  style: t.labelMedium!.copyWith(color: Ks.free),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapView extends ConsumerStatefulWidget {
  const _MapView(this.results);
  final List<SpaceResult> results;

  @override
  ConsumerState<_MapView> createState() => _MapViewState();
}

class _MapViewState extends ConsumerState<_MapView> {
  final _controller = MapController();
  bool _ready = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(queryProvider.select((q) => q.place), (_, p) {
      if (_ready) _controller.move(LatLng(p.lat, p.lng), 14.6);
    });
    final place = ref.watch(queryProvider).place;
    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: LatLng(place.lat, place.lng),
        initialZoom: 14.6,
        minZoom: 10,
        maxZoom: 18,
        backgroundColor: Ks.ground,
        onMapReady: () => _ready = true,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.khaalispot.app',
          maxNativeZoom: 19,
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: LatLng(place.lat, place.lng),
              width: 26,
              height: 26,
              child: Semantics(
                label: place.name,
                child: Container(
                  decoration: BoxDecoration(
                    color: Ks.free,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                  ),
                ),
              ),
            ),
            for (final r in widget.results)
              Marker(
                point: LatLng(r.space.lat, r.space.lng),
                width: 76,
                height: 48,
                child: Semantics(
                  button: true,
                  label:
                      '${r.space.title}, ${context.money(r.space.pricePerDay)}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.go('/home/space/${r.space.id}'),
                    child: Center(
                      child: ExcludeSemantics(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Ks.kerb,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: Ks.asphalt, width: 1.6),
                          ),
                          child: Text(
                            context.money(r.space.pricePerDay),
                            textScaler: TextScaler.noScaling,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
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

Future<void> pickPlace(BuildContext context, WidgetRef ref) async {
  final place = await showModalBottomSheet<Place>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const PlaceSheet(),
  );
  if (place == null) return;
  ref
      .read(queryProvider.notifier)
      .set(ref.read(queryProvider).copyWith(place: place));
}

/// Also used by owners to set where their space is.
class PlaceSheet extends StatefulWidget {
  const PlaceSheet({super.key});

  @override
  State<PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<PlaceSheet> {
  String _text = '';
  String? _problem;
  bool _settings = false;

  Future<void> _locate() async {
    setState(() => _problem = null);
    final off = context.tr(
      'Location is turned off on this device. Turn it on, or choose an area below.',
      'इस डिवाइस पर लोकेशन बंद है। चालू करें या नीचे से इलाका चुनें।',
    );
    final denied = context.tr(
      'Location access is not allowed. You can still choose an area below.',
      'लोकेशन की अनुमति नहीं है। आप नीचे से इलाका चुन सकते हैं।',
    );
    final failed = context.tr(
      'Could not find your location. Choose an area below.',
      'आपकी लोकेशन नहीं मिली। नीचे से इलाका चुनें।',
    );
    final label = context.tr('My location', 'मेरी लोकेशन');
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) setState(() => _problem = off);
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _problem = denied;
            _settings = permission == LocationPermission.deniedForever;
          });
        }
        return;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (mounted) {
        Navigator.pop(context, Place(label, '', p.latitude, p.longitude));
      }
    } catch (_) {
      if (mounted) setState(() => _problem = failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final found = places
        .where(
          (p) => '${p.name} ${p.city}'.toLowerCase().contains(
            _text.trim().toLowerCase(),
          ),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .75,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            TextField(
              onChanged: (v) => setState(() => _text = v),
              decoration: InputDecoration(
                labelText: context.tr(
                  'Search area or city',
                  'इलाका या शहर खोजें',
                ),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            ActionButton(
              outlined: true,
              icon: Icons.my_location,
              label: context.tr('Use my location', 'मेरी लोकेशन लें'),
              onPressed: _locate,
            ),
            if (_problem != null) ...[
              const SizedBox(height: 12),
              Notice(_problem!),
              if (_settings)
                TextButton(
                  onPressed: Geolocator.openAppSettings,
                  child: Text(context.tr('Open settings', 'सेटिंग खोलें')),
                ),
            ],
            const SizedBox(height: 8),
            for (final p in found)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.place_outlined),
                title: Text(p.name),
                subtitle: Text(p.city),
                onTap: () => Navigator.pop(context, p),
              ),
            if (found.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  context.tr(
                    'No match. This preview covers a few metro areas. Try “Mumbai”.',
                    'कुछ नहीं मिला। प्रीव्यू में कुछ ही इलाके हैं। “Mumbai” लिखकर देखें।',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TimeField extends StatelessWidget {
  const TimeField({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
    key: ValueKey('$label$value$min$max'),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (var m = min; m <= max; m += 30)
        DropdownMenuItem(value: m, child: Text(context.time(m))),
    ],
    onChanged: (v) => onChanged(v!),
  );
}

class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({super.key});

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  late SpaceQuery _q = ref.read(queryProvider);

  void _set(SpaceQuery q) => setState(() => _q = q);

  @override
  Widget build(BuildContext context) {
    final now = ref.read(storeProvider).now();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Heading(context.tr('How long?', 'कितने दिन?'), top: 0),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in PassType.values)
                  ChoiceChip(
                    label: Text(context.pass(p)),
                    selected: _q.pass == p,
                    onSelected: (_) => _set(_q.copyWith(pass: p)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                context.tr(
                  'Start ${context.date(_q.day)}',
                  '${context.date(_q.day)} से शुरू',
                ),
              ),
              onPressed: () async {
                final first = dateOnly(now);
                final d = await showDatePicker(
                  context: context,
                  initialDate: _q.day.isBefore(first) ? first : _q.day,
                  firstDate: first,
                  lastDate: first.add(const Duration(days: 60)),
                );
                if (d != null) _set(_q.copyWith(day: d));
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TimeField(
                    label: context.tr('Arrive', 'पहुँचना'),
                    value: _q.startMinute,
                    min: 7 * 60,
                    max: _q.endMinute - 60,
                    onChanged: (v) => _set(_q.copyWith(startMinute: v)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TimeField(
                    label: context.tr('Leave', 'निकलना'),
                    value: _q.endMinute,
                    min: _q.startMinute + 60,
                    max: 20 * 60,
                    onChanged: (v) => _set(_q.copyWith(endMinute: v)),
                  ),
                ),
              ],
            ),
            Heading(context.tr('Your vehicle', 'आपका वाहन')),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in VehicleSize.values)
                  ChoiceChip(
                    label: Text(context.vehicleSize(s)),
                    selected: _q.size == s,
                    onSelected: (_) => _set(_q.copyWith(size: s)),
                  ),
              ],
            ),
            Heading(
              context.tr(
                'Up to ${context.money(_q.maxPrice)} a day',
                '${context.money(_q.maxPrice)} / दिन तक',
              ),
            ),
            Slider(
              value: _q.maxPrice.toDouble(),
              min: 80,
              max: 400,
              divisions: 16,
              activeColor: Ks.free,
              label: context.money(_q.maxPrice),
              onChanged: (v) => _set(_q.copyWith(maxPrice: v.round())),
            ),
            Heading(
              context.tr(
                'Within ${_q.maxWalkMinutes} min walk',
                '${_q.maxWalkMinutes} मिनट पैदल तक',
              ),
              top: 4,
            ),
            Slider(
              value: _q.maxWalkMinutes.toDouble(),
              min: 5,
              max: 30,
              divisions: 5,
              activeColor: Ks.free,
              label: '${_q.maxWalkMinutes}',
              onChanged: (v) => _set(_q.copyWith(maxWalkMinutes: v.round())),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.tr('Covered parking only', 'सिर्फ़ ढकी हुई पार्किंग'),
              ),
              value: _q.coveredOnly,
              onChanged: (v) => _set(_q.copyWith(coveredOnly: v)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  ref.read(queryProvider.notifier).set(_q);
                  Navigator.pop(context);
                },
                child: Text(context.tr('Show spaces', 'जगहें दिखाएँ')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
