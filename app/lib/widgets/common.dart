import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../models/models.dart';

/// Keeps content readable on tablets and desktop browsers.
class KsPage extends StatelessWidget {
  const KsPage({
    super.key,
    this.title,
    required this.children,
    this.bottom,
    this.actions,
    this.maxWidth = 640,
  });

  final String? title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: title == null
        ? null
        : AppBar(title: Text(title!), actions: actions),
    body: SafeArea(
      bottom: bottom == null,
      child: ListView(
        padding: EdgeInsets.symmetric(horizontal: _side(context), vertical: 16),
        children: children,
      ),
    ),
    // In the scaffold's own slot, so messages appear above it. The padding
    // lifts it over the keyboard.
    bottomNavigationBar: bottom == null
        ? null
        : Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Ks.line)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: _side(context),
                    vertical: 12,
                  ),
                  child: bottom,
                ),
              ),
            ),
          ),
  );

  double _side(BuildContext context) {
    final spare = (MediaQuery.sizeOf(context).width - maxWidth) / 2;
    return spare > 20 ? spare : 20;
  }
}

/// Runs its action once, shows progress, and reports any failure.
class ActionButton extends StatefulWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.outlined = false,
    this.danger = false,
  });

  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  final bool outlined;
  final bool danger;

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    await guard(context, widget.onPressed!);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !_busy;
    // No spinner while a sheet or dialog opened by this button is on top.
    final spin = _busy && (ModalRoute.isCurrentOf(context) ?? true);
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (spin)
          const Padding(
            padding: EdgeInsets.only(right: 10),
            child: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Ks.asphalt,
              ),
            ),
          )
        else if (widget.icon != null)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Icon(widget.icon, size: 20),
          ),
        Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
      ],
    );
    return SizedBox(
      width: double.infinity,
      child: widget.outlined
          ? OutlinedButton(
              onPressed: enabled ? _run : null,
              style: widget.danger
                  ? OutlinedButton.styleFrom(
                      foregroundColor: Ks.stop,
                      side: const BorderSide(color: Ks.stop, width: 1.4),
                    )
                  : null,
              child: child,
            )
          : FilledButton(onPressed: enabled ? _run : null, child: child),
    );
  }
}

void toast(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

/// Returns true when [action] finished without an error.
Future<bool> guard(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (context.mounted) toast(context, context.failure(e));
    return false;
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String yes,
  bool danger = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(c.tr('Go back', 'वापस')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(64, 48),
              backgroundColor: danger ? Ks.stop : Ks.kerb,
              foregroundColor: danger ? Colors.white : Ks.asphalt,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Ks.radius),
        side: BorderSide(color: color == Colors.white ? Ks.line : color),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.top = 16});
  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 10),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

class Fact extends StatelessWidget {
  const Fact(this.label, this.value, {super.key, this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: strong
                  ? t.titleMedium
                  : t.bodyMedium!.copyWith(color: Ks.slate),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: strong ? t.titleLarge : t.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = Ks.ground, this.ink});
  final String text;
  final Color color;
  final Color? ink;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelSmall!
          .copyWith(color: ink ?? Ks.asphalt),
    ),
  );
}

class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});
  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, ink) = switch (status) {
      BookingStatus.confirmed ||
      BookingStatus.checkedIn => (Ks.freeSoft, Ks.free),
      BookingStatus.overstayed => (Ks.stopSoft, Ks.stop),
      BookingStatus.disputed => (Ks.kerbSoft, Ks.asphalt),
      _ => (Ks.ground, Ks.slate),
    };
    return Tag(context.status(status), color: bg, ink: ink);
  }
}

class Notice extends StatelessWidget {
  const Notice(
    this.text, {
    super.key,
    this.icon = Icons.info_outline,
    this.color = Ks.kerbSoft,
  });
  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Panel(
    color: color,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 21),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
  });
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Column(
      children: [
        const SizedBox(
          height: 130,
          width: 220,
          child: BayArt(seed: 1, occupied: false),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(body, textAlign: TextAlign.center),
        if (action != null) ...[
          const SizedBox(height: 18),
          FilledButton(onPressed: onAction, child: Text(action!)),
        ],
      ],
    ),
  );
}

class ErrorView extends StatelessWidget {
  const ErrorView(this.error, this.onRetry, {super.key});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        const Icon(Icons.cloud_off_outlined, size: 44, color: Ks.slate),
        const SizedBox(height: 14),
        Text(context.failure(error), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: onRetry,
          child: Text(context.tr('Try again', 'फिर कोशिश करें')),
        ),
      ],
    ),
  );
}

class Loading extends StatelessWidget {
  const Loading({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr('Loading', 'लोड हो रहा है'),
    child: const Padding(
      padding: EdgeInsets.all(48),
      child: Center(child: CircularProgressIndicator()),
    ),
  );
}

/// A strip of the whole day. Green is when the space is free to rent.
class HoursBar extends StatelessWidget {
  const HoursBar({
    super.key,
    required this.start,
    required this.end,
    this.ownerBack,
  });
  final int start;
  final int end;
  final int? ownerBack;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr(
      'Free ${context.hours(start, end)}',
      '${context.hours(start, end)} खाली',
    ),
    child: ExcludeSemantics(
      child: SizedBox(
        height: 14,
        width: double.infinity,
        child: CustomPaint(painter: _HoursPainter(start, end, ownerBack)),
      ),
    ),
  );
}

class _HoursPainter extends CustomPainter {
  _HoursPainter(this.start, this.end, this.back);
  final int start, end;
  final int? back;
  static const _from = 360, _to = 1380;

  @override
  void paint(Canvas canvas, Size size) {
    double x(int m) =>
        ((m - _from) / (_to - _from)).clamp(0.0, 1.0) * size.width;
    final r = Radius.circular(size.height / 2);
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, r));
    canvas.drawRect(Offset.zero & size, Paint()..color = Ks.line);
    canvas.drawRect(
      Rect.fromLTRB(x(start), 0, x(end), size.height),
      Paint()..color = Ks.free,
    );
    if (back != null) {
      canvas.drawRect(
        Rect.fromLTRB(x(end), 0, x(back!), size.height),
        Paint()..color = Ks.kerb,
      );
    }
    final tick = Paint()
      ..color = Colors.white.withValues(alpha: .55)
      ..strokeWidth = 1;
    for (var m = _from + 60; m < _to; m += 60) {
      canvas.drawLine(
        Offset(x(m), size.height * .3),
        Offset(x(m), size.height * .7),
        tick,
      );
    }
  }

  @override
  bool shouldRepaint(_HoursPainter o) =>
      o.start != start || o.end != end || o.back != back;
}

/// Top view of a bay, drawn in code. Used when a listing has no photo.
class BayArt extends StatelessWidget {
  const BayArt({
    super.key,
    required this.seed,
    this.occupied = false,
    this.radius = Ks.radius,
  });
  final int seed;
  final bool occupied;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: CustomPaint(
      painter: _BayPainter(seed, occupied),
      child: const SizedBox.expand(),
    ),
  );
}

class _BayPainter extends CustomPainter {
  _BayPainter(this.seed, this.occupied);
  final int seed;
  final bool occupied;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Ks.asphalt);
    final bay = size.height * .62;
    // An odd number keeps the free spot in the centre.
    var count = (size.width / bay).ceil() + 1;
    if (count.isEven) count++;
    final left = (size.width - count * bay) / 2;
    final top = size.height * .12, bottom = size.height * .92;
    final paint = Paint()
      ..color = Ks.paint.withValues(alpha: .85)
      ..strokeWidth = size.height * .028;
    final mid = count ~/ 2;
    for (var i = 0; i <= count; i++) {
      final x = left + i * bay;
      canvas.drawLine(Offset(x, top), Offset(x, bottom), paint);
    }
    canvas.drawLine(Offset(0, top), Offset(size.width, top), paint);
    const colours = [Color(0xFF6F8580), Color(0xFFA9B7AF), Color(0xFF3F5A53)];
    for (var i = 0; i < count; i++) {
      final cx = left + (i + .5) * bay;
      if (i == mid && !occupied) {
        canvas.drawCircle(
          Offset(cx, (top + bottom) / 2),
          bay * .17,
          Paint()..color = Ks.kerb,
        );
      } else {
        _car(
          canvas,
          Offset(cx, (top + bottom) / 2 + size.height * .02),
          bay * .52,
          size.height * .64,
          i == mid ? Ks.kerb : colours[(seed + i) % 3],
        );
      }
    }
  }

  void _car(Canvas c, Offset o, double w, double h, Color color) {
    final body = Rect.fromCenter(center: o, width: w, height: h);
    c.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(w * .3)),
      Paint()..color = color,
    );
    final glass = Paint()..color = Ks.asphalt.withValues(alpha: .7);
    RRect g(double t, double b) => RRect.fromRectAndRadius(
      Rect.fromLTRB(
        body.left + w * .14,
        body.top + h * t,
        body.right - w * .14,
        body.top + h * b,
      ),
      Radius.circular(w * .1),
    );
    c.drawRRect(g(.24, .38), glass);
    c.drawRRect(g(.76, .86), glass);
  }

  @override
  bool shouldRepaint(_BayPainter o) => o.seed != seed || o.occupied != occupied;
}

class SpaceImage extends StatelessWidget {
  const SpaceImage(this.space, {super.key, this.radius = Ks.radius});
  final Space space;
  final double radius;

  @override
  Widget build(BuildContext context) => space.photos.isEmpty
      ? BayArt(seed: space.title.length, radius: radius)
      : ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.memory(
            base64Decode(space.photos.first),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            semanticLabel: space.title,
          ),
        );
}

/// Takes or chooses photos and stores them small enough to keep offline.
class PhotoField extends StatelessWidget {
  const PhotoField({
    super.key,
    required this.photos,
    required this.onChanged,
    this.max = 3,
  });
  final List<String> photos;
  final ValueChanged<List<String>> onChanged;
  final int max;

  Future<void> _add(BuildContext context, ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 55,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 700 * 1024) {
        if (context.mounted) {
          toast(
            context,
            context.tr(
              'That photo is too large. Choose a smaller one.',
              'फ़ोटो बहुत बड़ी है। छोटी फ़ोटो चुनें।',
            ),
          );
        }
        return;
      }
      onChanged([...photos, base64Encode(bytes)]);
    } on PlatformException {
      if (context.mounted) {
        toast(
          context,
          context.tr(
            'Photo access is off. Allow it in your phone settings, or continue without a photo.',
            'फ़ोटो की अनुमति बंद है। फ़ोन सेटिंग में चालू करें या बिना फ़ोटो आगे बढ़ें।',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 10,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (var i = 0; i < photos.length; i++)
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                base64Decode(photos[i]),
                width: 92,
                height: 92,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: IconButton.filled(
                tooltip: context.tr('Remove photo', 'फ़ोटो हटाएँ'),
                iconSize: 16,
                onPressed: () => onChanged([...photos]..removeAt(i)),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      if (photos.length < max) ...[
        OutlinedButton.icon(
          onPressed: () => _add(context, ImageSource.camera),
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(context.tr('Camera', 'कैमरा')),
        ),
        OutlinedButton.icon(
          onPressed: () => _add(context, ImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(context.tr('Gallery', 'गैलरी')),
        ),
      ],
    ],
  );
}

/// The K made of a kerb and two bay lines, with the free spot between them.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 48, this.light = false});
  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'KhaaliSpot',
    child: SizedBox(
      width: size * .905,
      height: size,
      child: CustomPaint(painter: _LogoPainter(light)),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.light);
  final bool light;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height / 360;
    canvas
      ..scale(k)
      ..translate(-96, -76);
    final p = Paint()
      ..color = light ? Ks.paint : Ks.asphalt
      ..style = PaintingStyle.stroke
      ..strokeWidth = 58
      ..strokeJoin = StrokeJoin.miter;
    canvas
      ..drawLine(const Offset(137, 92), const Offset(137, 420), p)
      ..drawPath(
        Path()
          ..moveTo(350, 113)
          ..lineTo(207, 256)
          ..lineTo(350, 399),
        p,
      )
      ..drawCircle(const Offset(364, 256), 46, Paint()..color = Ks.kerb);
  }

  @override
  bool shouldRepaint(_LogoPainter o) => o.light != light;
}
