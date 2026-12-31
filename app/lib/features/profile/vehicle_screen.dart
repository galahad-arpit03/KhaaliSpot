import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/rules.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class VehicleScreen extends ConsumerStatefulWidget {
  const VehicleScreen({super.key});

  @override
  ConsumerState<VehicleScreen> createState() => _VehicleScreenState();
}

class _VehicleScreenState extends ConsumerState<VehicleScreen> {
  final _plate = TextEditingController();
  VehicleSize _size = VehicleSize.hatchback;
  String? _error;

  @override
  void dispose() {
    _plate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final plate = Rules.normalPlate(_plate.text);
    final String? error;
    if (!Rules.validPlate(plate)) {
      error = context.tr(
        'Enter the full number, like MH 02 AB 1234.',
        'पूरा नंबर डालें, जैसे MH 02 AB 1234।',
      );
    } else if (ref.read(vehiclesProvider).any((v) => v.number == plate)) {
      error = context.tr(
        'You have already added this vehicle.',
        'यह वाहन पहले से जुड़ा है।',
      );
    } else {
      error = null;
    }
    setState(() => _error = error);
    if (error != null) return;
    await ref.read(authRepoProvider).addVehicle(plate, _size);
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go('/home');
  }

  @override
  Widget build(BuildContext context) => KsPage(
    title: context.tr('Add vehicle', 'वाहन जोड़ें'),
    bottom: ActionButton(
      key: const ValueKey('save-vehicle'),
      label: context.tr('Save vehicle', 'वाहन सेव करें'),
      onPressed: _save,
    ),
    children: [
      TextField(
        key: const ValueKey('plate'),
        controller: _plate,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        inputFormatters: [LengthLimitingTextInputFormatter(14)],
        decoration: InputDecoration(
          labelText: context.tr('Registration number', 'रजिस्ट्रेशन नंबर'),
          helperText: context.tr(
            'The guard checks this at the gate.',
            'गार्ड गेट पर यही जाँचता है।',
          ),
          errorText: _error,
        ),
      ),
      Heading(context.tr('Size', 'आकार'), top: 24),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final s in VehicleSize.values)
            ChoiceChip(
              label: Text(context.vehicleSize(s)),
              selected: _size == s,
              onSelected: (_) => setState(() => _size = s),
            ),
        ],
      ),
    ],
  );
}
