import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/rules.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../driver/search_tab.dart' show PlaceSheet, TimeField;

class AddSpaceScreen extends ConsumerStatefulWidget {
  const AddSpaceScreen({super.key});

  @override
  ConsumerState<AddSpaceScreen> createState() => _AddSpaceScreenState();
}

class _AddSpaceScreenState extends ConsumerState<AddSpaceScreen> {
  static const _steps = 3;
  int _step = 0;

  final _title = TextEditingController();
  final _bay = TextEditingController();
  final _access = TextEditingController();
  Place? _place;
  SpaceType _type = SpaceType.house;
  Controller _controller = Controller.owner;
  VehicleSize _size = VehicleSize.sedan;
  bool _covered = false;
  bool _proof = false;
  bool _agree = false;
  List<String> _photos = const [];
  Set<int> _days = {1, 2, 3, 4, 5};
  int _start = 11 * 60;
  int _return = 18 * 60;
  double _price = 150;

  @override
  void dispose() {
    _title.dispose();
    _bay.dispose();
    _access.dispose();
    super.dispose();
  }

  bool get _valid => switch (_step) {
    0 =>
      _title.text.trim().length >= 3 &&
          _bay.text.trim().isNotEmpty &&
          _place != null,
    1 => _days.isNotEmpty,
    _ => _agree && (_controller == Controller.owner || _proof),
  };

  Future<void> _next() async {
    if (_step < _steps - 1) {
      FocusScope.of(context).unfocus();
      setState(() => _step++);
      return;
    }
    final id = 'my${DateTime.now().millisecondsSinceEpoch}';
    await ref
        .read(spaceRepoProvider)
        .submit(
          Space(
            id: id,
            title: _title.text.trim(),
            area: _place!.name,
            bay: _bay.text.trim(),
            access: _access.text.trim(),
            lat: _place!.lat,
            lng: _place!.lng,
            type: _type,
            controller: _controller,
            maxSize: _size,
            covered: _covered,
            pricePerDay: _price.round(),
            weekdays: _days,
            startMinute: _start,
            returnMinute: _return,
            status: ListingStatus.inReview,
            photos: _photos,
            mine: true,
          ),
        );
    if (mounted) context.go('/home/manage/$id');
  }

  void _back() => _step == 0 ? context.go('/home') : setState(() => _step--);

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _step == 0,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _back();
    },
    child: KsPage(
      key: ValueKey(_step),
      title: context.tr(
        'List a space ·  ${_step + 1} of $_steps',
        'जगह जोड़ें ·  $_steps में से ${_step + 1}',
      ),
      bottom: Row(
        children: [
          if (_step > 0) ...[
            OutlinedButton(
              onPressed: _back,
              child: Text(context.tr('Back', 'पीछे')),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: ActionButton(
              key: ValueKey('next$_step'),
              label: _step == _steps - 1
                  ? context.tr('Submit for review', 'जाँच के लिए भेजें')
                  : context.tr('Continue', 'आगे बढ़ें'),
              onPressed: _valid ? _next : null,
            ),
          ),
        ],
      ),
      children: [
        LinearProgressIndicator(
          value: (_step + 1) / _steps,
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
          backgroundColor: Ks.line,
        ),
        const SizedBox(height: 20),
        ...switch (_step) {
          0 => _where(context),
          1 => _when(context),
          _ => _permission(context),
        },
      ],
    ),
  );

  List<Widget> _where(BuildContext context) => [
    TextField(
      key: const ValueKey('space-title'),
      controller: _title,
      inputFormatters: [LengthLimitingTextInputFormatter(50)],
      onChanged: (_) => setState(() {}),
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: context.tr(
          'Name drivers will see',
          'ड्राइवरों को दिखने वाला नाम',
        ),
        helperText: context.tr(
          'For example, Garden Lane house. Leave out your flat number.',
          'जैसे, गार्डन लेन मकान। फ़्लैट नंबर न लिखें।',
        ),
      ),
    ),
    const SizedBox(height: 16),
    Panel(
      onTap: () async {
        final p = await showModalBottomSheet<Place>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => const PlaceSheet(),
        );
        if (p != null) setState(() => _place = p);
      },
      child: Row(
        children: [
          const Icon(Icons.place_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _place?.name ?? context.tr('Choose the area', 'इलाका चुनें'),
            ),
          ),
          const Icon(Icons.expand_more),
        ],
      ),
    ),
    const SizedBox(height: 4),
    TextField(
      key: const ValueKey('space-bay'),
      controller: _bay,
      inputFormatters: [LengthLimitingTextInputFormatter(30)],
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: context.tr('Bay number or position', 'बे नंबर या जगह'),
        helperText: context.tr(
          'Shown only after someone books.',
          'सिर्फ़ बुकिंग के बाद दिखता है।',
        ),
      ),
    ),
    const SizedBox(height: 16),
    TextField(
      controller: _access,
      minLines: 2,
      maxLines: 4,
      inputFormatters: [LengthLimitingTextInputFormatter(200)],
      decoration: InputDecoration(
        labelText: context.tr(
          'How to get in (optional)',
          'अंदर कैसे आएँ (वैकल्पिक)',
        ),
        alignLabelWithHint: true,
      ),
    ),
    Heading(context.tr('Type of place', 'जगह का प्रकार')),
    Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final v in SpaceType.values)
          ChoiceChip(
            label: Text(context.spaceType(v)),
            selected: _type == v,
            onSelected: (_) => setState(() {
              _type = v;
              if (v == SpaceType.society) _controller = Controller.society;
            }),
          ),
      ],
    ),
    Heading(context.tr('Largest vehicle that fits', 'सबसे बड़ा वाहन')),
    Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final v in VehicleSize.values)
          ChoiceChip(
            label: Text(context.vehicleSize(v)),
            selected: _size == v,
            onSelected: (_) => setState(() => _size = v),
          ),
      ],
    ),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(context.tr('It is covered', 'ऊपर छत है')),
      value: _covered,
      onChanged: (v) => setState(() => _covered = v),
    ),
    Heading(context.tr('Photos', 'फ़ोटो')),
    PhotoField(photos: _photos, onChanged: (p) => setState(() => _photos = p)),
  ];

  List<Widget> _when(BuildContext context) {
    final split = Rules.split(
      _price.round(),
      society: _controller == Controller.society,
    );
    return [
      Heading(
        context.tr('Which days are you away?', 'आप किन दिनों बाहर रहते हैं?'),
        top: 0,
      ),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (var i = 1; i <= 7; i++)
            FilterChip(
              showCheckmark: false,
              label: Text(context.weekdayLetters[i - 1]),
              labelStyle: Theme.of(context).textTheme.labelMedium!
                  .copyWith(color: _days.contains(i) ? Ks.paint : Ks.asphalt),
              selected: _days.contains(i),
              onSelected: (on) => setState(
                () => _days = on ? {..._days, i} : ({..._days}..remove(i)),
              ),
            ),
        ],
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: TimeField(
              label: context.tr('Free from', 'कब से खाली'),
              value: _start,
              min: 6 * 60,
              max: _return - 120,
              onChanged: (v) => setState(() => _start = v),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TimeField(
              label: context.tr('I am back at', 'मैं लौटूँगा/लौटूँगी'),
              value: _return,
              min: _start + 120,
              max: 23 * 60,
              onChanged: (v) => setState(() => _return = v),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      HoursBar(
        start: _start,
        end: _return - Space.returnBuffer,
        ownerBack: _return,
      ),
      const SizedBox(height: 8),
      Text(
        context.tr(
          'Drivers must leave by ${context.time(_return - Space.returnBuffer)}, 30 minutes before you return.',
          'ड्राइवर ${context.time(_return - Space.returnBuffer)} तक निकलेंगे, आपके लौटने से 30 मिनट पहले।',
        ),
      ),
      Heading(
        context.tr(
          '${context.money(_price.round())} a day',
          '${context.money(_price.round())} / दिन',
        ),
        top: 24,
      ),
      Slider(
        value: _price,
        min: 50,
        max: 400,
        divisions: 35,
        activeColor: Ks.free,
        label: context.money(_price.round()),
        onChanged: (v) => setState(() => _price = v),
      ),
      Panel(
        child: Column(
          children: [
            Fact(
              context.tr('You receive per day', 'आपको रोज़ मिलेगा'),
              context.money(split.owner),
              strong: true,
            ),
            if (split.society > 0)
              Fact(
                context.tr('Your society receives', 'सोसाइटी को मिलेगा'),
                context.money(split.society),
              ),
            Fact(
              context.tr('KhaaliSpot fee', 'KhaaliSpot शुल्क'),
              context.money(split.platform),
            ),
            Fact(
              context.tr('If booked for 22 days', '22 दिन बुक रहने पर'),
              context.money(split.owner * 22),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _permission(BuildContext context) => [
    Heading(
      context.tr('Who controls this space?', 'यह जगह किसके अधिकार में है?'),
      top: 0,
    ),
    RadioGroup<Controller>(
      groupValue: _controller,
      onChanged: (v) => setState(() {
        _controller = v!;
        _proof = false;
      }),
      child: Column(
        children: [
          for (final (v, label) in [
            (
              Controller.owner,
              context.tr('I own it outright', 'यह पूरी तरह मेरी है'),
            ),
            (
              Controller.landlord,
              context.tr('My landlord', 'मेरे मकान मालिक के'),
            ),
            (
              Controller.society,
              context.tr('A housing society', 'हाउसिंग सोसाइटी के'),
            ),
          ])
            RadioListTile<Controller>(
              contentPadding: EdgeInsets.zero,
              value: v,
              title: Text(label),
            ),
        ],
      ),
    ),
    const SizedBox(height: 12),
    if (_controller != Controller.owner) ...[
      Notice(
        context.tr(
          'You need written permission before a space can go live. Paying for a bay does not always give you the right to rent it out.',
          'जगह चालू होने से पहले लिखित अनुमति ज़रूरी है। बे का पैसा देने से हमेशा किराए पर देने का हक नहीं मिलता।',
        ),
      ),
      Panel(
        child: CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _proof,
          onChanged: (v) => setState(() => _proof = v!),
          title: Text(
            context.tr(
              'Attach a sample permission letter',
              'नमूना अनुमति पत्र लगाएँ',
            ),
          ),
          subtitle: Text(
            context.tr(
              'The preview does not collect real documents.',
              'प्रीव्यू असली दस्तावेज़ नहीं लेता।',
            ),
          ),
        ),
      ),
    ],
    CheckboxListTile(
      key: const ValueKey('agree'),
      contentPadding: EdgeInsets.zero,
      value: _agree,
      onChanged: (v) => setState(() => _agree = v!),
      title: Text(
        context.tr(
          'I am allowed to rent out this space, and it will be empty at the times I listed.',
          'मुझे यह जगह किराए पर देने की अनुमति है और बताए समय पर यह खाली रहेगी।',
        ),
      ),
    ),
  ];
}
