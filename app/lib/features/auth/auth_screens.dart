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

class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key, this.light = false});
  final bool light;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    style: TextButton.styleFrom(foregroundColor: light ? Ks.paint : Ks.asphalt),
    onPressed: () =>
        ref.read(localeProvider.notifier).set(context.isHindi ? 'en' : 'hi'),
    child: Text(context.isHindi ? 'English' : 'हिन्दी'),
  );
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Ks.asphalt,
      // Light status bar icons on the dark background.
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Logo(size: 36, light: true),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'KhaaliSpot',
                                  style: t.titleLarge!.copyWith(
                                    color: Ks.paint,
                                  ),
                                ),
                              ),
                              const LanguageToggle(light: true),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            child: SizedBox(
                              height: (box.maxHeight * .32).clamp(140, 300),
                              child: const BayArt(seed: 2),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr(
                                  'Someone’s empty space is your parking.',
                                  'किसी की खाली जगह, आपकी पार्किंग।',
                                ),
                                style: t.displaySmall!.copyWith(
                                  color: Ks.paint,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                context.tr(
                                  'Book a bay near work while its owner is out. Have a space of your own? Earn from the hours it sits empty.',
                                  'मालिक के बाहर रहने पर अपने ऑफ़िस के पास पार्किंग बुक करें। अपनी जगह है? खाली घंटों से कमाएँ।',
                                ),
                                style: t.bodyLarge!.copyWith(
                                  color: Ks.paint.withValues(alpha: .82),
                                ),
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: () => context.go('/login'),
                                  child: Text(
                                    context.tr('Get started', 'शुरू करें'),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                context.tr(
                                  'Preview version. Listings are samples and no real money is used.',
                                  'प्रीव्यू संस्करण। जगहें नमूना हैं और असली पैसा नहीं लगता।',
                                ),
                                style: t.bodySmall!.copyWith(
                                  color: Ks.paint.withValues(alpha: .7),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!Rules.validPhone(_phone.text)) {
      setState(
        () => _error = context.tr(
          'Enter a 10-digit Indian mobile number.',
          '10 अंकों का भारतीय मोबाइल नंबर डालें।',
        ),
      );
      return;
    }
    await ref.read(authRepoProvider).requestCode(_phone.text);
    if (mounted) {
      setState(() {
        _sent = true;
        _error = null;
      });
    }
  }

  Future<void> _verify() async {
    await ref.read(authRepoProvider).verifyCode(_phone.text, _code.text);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return KsPage(
      title: '',
      actions: const [LanguageToggle(), SizedBox(width: 12)],
      bottom: _sent
          ? ActionButton(
              key: const ValueKey('verify'),
              label: context.tr('Verify and continue', 'जाँचें और आगे बढ़ें'),
              onPressed: _code.text.length == 6 ? _verify : null,
            )
          : ActionButton(
              key: const ValueKey('send'),
              label: context.tr('Send code', 'कोड भेजें'),
              onPressed: _send,
            ),
      children: [
        Text(
          _sent
              ? context.tr('Enter the code', 'कोड डालें')
              : context.tr('Your mobile number', 'आपका मोबाइल नंबर'),
          style: t.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          _sent
              ? context.tr(
                  'For +91 ${_phone.text}. This preview does not send an SMS.',
                  '+91 ${_phone.text} के लिए। यह प्रीव्यू SMS नहीं भेजता।',
                )
              : context.tr(
                  'You will use this to sign in. It stays on this device.',
                  'इससे आप साइन इन करेंगे। यह इसी डिवाइस पर रहता है।',
                ),
        ),
        const SizedBox(height: 24),
        if (!_sent)
          TextField(
            key: const ValueKey('phone'),
            controller: _phone,
            autofocus: true,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            onSubmitted: (_) => guard(context, _send),
            decoration: InputDecoration(
              labelText: context.tr('Mobile number', 'मोबाइल नंबर'),
              prefixText: '+91 ',
              errorText: _error,
            ),
          )
        else ...[
          TextField(
            key: const ValueKey('code'),
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: t.headlineMedium!.copyWith(letterSpacing: 8),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: context.tr('6-digit code', '6 अंकों का कोड'),
            ),
          ),
          const SizedBox(height: 16),
          Notice(
            context.tr('Preview code: 123456', 'प्रीव्यू कोड: 123456'),
            icon: Icons.key_outlined,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() {
                _sent = false;
                _code.clear();
              }),
              child: Text(context.tr('Change number', 'नंबर बदलें')),
            ),
          ),
        ],
      ],
    );
  }
}

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _name = TextEditingController();
  Role _role = Role.driver;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget option(Role role, IconData icon, String title, String body) {
      final on = _role == role;
      return Semantics(
        selected: on,
        button: true,
        child: Panel(
          color: on ? Ks.kerbSoft : Colors.white,
          onTap: () => setState(() => _role = role),
          child: Row(
            children: [
              Icon(icon, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleMedium),
                    Text(body, style: t.bodySmall),
                  ],
                ),
              ),
              Icon(on ? Icons.check_circle : Icons.circle_outlined),
            ],
          ),
        ),
      );
    }

    return KsPage(
      title: '',
      bottom: ActionButton(
        label: context.tr('Continue', 'आगे बढ़ें'),
        onPressed: _name.text.trim().length < 2
            ? null
            : () async {
                await ref.read(roleProvider.notifier).set(_role);
                await ref
                    .read(authRepoProvider)
                    .updateProfile(name: _name.text.trim());
              },
      ),
      children: [
        Text(
          context.tr('What should we call you?', 'हम आपको क्या बुलाएँ?'),
          style: t.headlineMedium,
        ),
        const SizedBox(height: 20),
        TextField(
          key: const ValueKey('name'),
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [LengthLimitingTextInputFormatter(40)],
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: context.tr('Name', 'नाम')),
        ),
        Heading(
          context.tr('What brings you here?', 'आप यहाँ किसलिए आए हैं?'),
          top: 28,
        ),
        option(
          Role.driver,
          Icons.directions_car_outlined,
          context.tr('I need parking', 'मुझे पार्किंग चाहिए'),
          context.tr('Find a space near work', 'काम के पास जगह खोजें'),
        ),
        option(
          Role.owner,
          Icons.local_parking,
          context.tr('I have a space', 'मेरे पास जगह है'),
          context.tr('Earn while it is empty', 'खाली रहने पर कमाएँ'),
        ),
        Text(
          context.tr(
            'You can switch any time from your profile.',
            'प्रोफ़ाइल से कभी भी बदल सकते हैं।',
          ),
          style: t.bodySmall,
        ),
      ],
    );
  }
}
