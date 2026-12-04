import 'dart:ui' show ImageFilter, FontVariation;
import 'package:flutter/material.dart';
import 'icons/ai.dart';
import 'l10n.dart';
import 'phone_info.dart';
import 'store.dart';

const kBg = Color(0xFF010207);
const kBlue = Color(0xFF3B82F6);
const kBlueDeep = Color(0xFF1D4ED8);
const kText = Color(0xFFE6EDF7);
const kMuted = Color(0xFF8A97AD);
const kRed = Color(0xFFEF4444);
const _glass = Color(0x0FFFFFFF);
const _glassEdge = Color(0x1FFFFFFF);

ThemeData buildTheme() => ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      fontFamily: 'Cairo',
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: const ColorScheme.dark(primary: kBlue, secondary: kBlue, surface: Color(0xFF05070D)),
      iconTheme: const IconThemeData(color: kText),
      textTheme: const TextTheme().apply(bodyColor: kText, displayColor: kText),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : kMuted),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kBlue : const Color(0x22FFFFFF)),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );

class GlassBg extends StatelessWidget {
  final Widget child;
  const GlassBg({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    Widget blob(double size, Alignment a, double op) => Align(
          alignment: a,
          child: Container(
            width: size, height: size,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [kBlueDeep.withOpacity(op), Colors.transparent])),
          ),
        );
    return Container(
      color: kBg,
      child: Stack(children: [
        blob(420, const Alignment(-1.2, -1.1), .30),
        blob(380, const Alignment(1.3, 0.2), .18),
        blob(460, const Alignment(-0.4, 1.3), .22),
        child,
      ]),
    );
  }
}

class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool blur;
  final Color? tint;
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.radius = 22, this.blur = false, this.tint});
  @override
  Widget build(BuildContext context) {
    final g = Store.settings.i('glass');
    final fill = Color.fromARGB((8 + g * 0.34).round(), 255, 255, 255);
    final edge = Color.fromARGB((20 + g * 0.35).round(), 255, 255, 255);
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: tint ?? fill,
        border: Border.all(color: edge, width: 1),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.fromARGB((10 + g * 0.2).round(), 255, 255, 255), const Color(0x04FFFFFF)]),
      ),
      child: child,
    );
    if (!blur) return box;
    final sigma = Store.settings.i('blur').toDouble();
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma), child: box));
  }
}

/// Marks a page that was pushed on top of the tabs so its header shows a back button.
class Pushed extends InheritedWidget {
  const Pushed({super.key, required super.child});
  static bool of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Pushed>() != null;
  @override
  bool updateShouldNotify(Pushed old) => false;
}

class Logo extends StatelessWidget {
  final double size;
  final bool icon;
  const Logo({super.key, this.size = 40, this.icon = false});
  @override
  Widget build(BuildContext context) => Image.asset(icon ? 'assets/logo/logo_icon.png' : 'assets/logo/logo.png', width: size, height: size, filterQuality: FilterQuality.high);
}

class Tap extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLong;
  final double radius;
  const Tap({super.key, required this.child, this.onTap, this.onLong, this.radius = 22});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, onLongPress: onLong, child: child),
      );
}

class GButton extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;
  const GButton({super.key, required this.icon, required this.label, required this.onTap, this.primary = false});
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap, radius: 18,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: primary ? const LinearGradient(colors: [kBlue, kBlueDeep]) : null,
            color: primary ? null : _glass,
            border: Border.all(color: primary ? const Color(0x553B82F6) : _glassEdge),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Ai(icon, size: 20, color: Colors.white), const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
          ]),
        ),
      );
}

class Hdr extends StatelessWidget {
  final String title;
  final bool back;
  final List<Widget> actions;
  const Hdr(this.title, {super.key, this.back = false, this.actions = const []});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Row(children: [
          if (back || Pushed.of(context)) ...[
            Tap(onTap: () => Navigator.pop(context), radius: 14, child: Padding(padding: const EdgeInsets.all(6), child: Ai(isAr ? 'chevR' : 'chevL', size: 26))),
            const SizedBox(width: 6),
          ],
          Expanded(child: Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, fontVariations: [FontVariation('wght', 700)]))),
          ...actions,
        ]),
      );
}

class Pg extends StatelessWidget {
  final String title;
  final Widget child;
  final bool back;
  final List<Widget> actions;
  const Pg({super.key, required this.title, required this.child, this.back = true, this.actions = const []});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(child: Column(children: [Hdr(title, back: back, actions: actions), Expanded(child: child)])),
      );
}

class SwitchRow extends StatelessWidget {
  final String icon, title;
  final String? sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const SwitchRow({super.key, required this.icon, required this.title, this.sub, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Ai(icon, size: 22, color: value ? kBlue : kMuted), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            if (sub != null) Text(sub!, style: const TextStyle(fontSize: 12, color: kMuted)),
          ])),
          Switch(value: value, onChanged: onChanged),
        ]),
      );
}

class NavTile extends StatelessWidget {
  final String icon, title;
  final String? sub;
  final VoidCallback onTap;
  const NavTile({super.key, required this.icon, required this.title, this.sub, required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Tap(
          onTap: onTap,
          child: Glass(
            child: Row(children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(color: const Color(0x223B82F6), borderRadius: BorderRadius.circular(14)),
                child: Center(child: Ai(icon, size: 22, color: kBlue)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                if (sub != null) Text(sub!, style: const TextStyle(fontSize: 12, color: kMuted)),
              ])),
              Ai(isAr ? 'chevL' : 'chevR', size: 20, color: kMuted),
            ]),
          ),
        ),
      );
}

class Pill extends StatelessWidget {
  final String text;
  final String? icon;
  final Color color;
  const Pill(this.text, {super.key, this.icon, this.color = kBlue});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: color.withOpacity(.16), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(.35))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Ai(icon!, size: 14, color: color), const SizedBox(width: 5)],
          Text(text, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
        ]),
      );
}

class Empty extends StatelessWidget {
  final String icon;
  const Empty({super.key, this.icon = 'shield'});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Ai(icon, size: 56, color: const Color(0x443B82F6), weight: 1.4), const SizedBox(height: 10),
          Text(tr('empty'), style: const TextStyle(color: kMuted)),
        ]),
      );
}

/// Info chips for a number: kind, operator, governorate, contact, spam, etc.
List<Widget> infoChips(String number, {bool spam = false, bool force = false}) {
  if (!force && !Store.settings.b('showChips') && !spam) return <Widget>[];
  final i = describe(number);
  final ar = isAr;
  final out = <Widget>[];
  switch (i.kind) {
    case 'hidden': out.add(Pill(tr('hiddenNum'), icon: 'eyeOff', color: kMuted)); break;
    case 'mobile': out.add(Pill(tr('mobile'), icon: 'smartphone')); break;
    case 'landline': out.add(Pill(tr('landline'), icon: 'phone')); break;
    case 'service': out.add(Pill(tr('service'), icon: 'headset')); break;
    case 'emergency': out.add(Pill(tr('emergencyNum'), icon: 'alert', color: kRed)); break;
    case 'intl': out.add(Pill(tr('intl'), icon: 'globe', color: const Color(0xFFF59E0B))); break;
  }
  if (i.op != null) out.add(Pill(i.op![ar ? 0 : 1], icon: 'signal'));
  if (i.area != null) out.add(Pill(i.area![ar ? 0 : 1], icon: 'pin'));
  if (spam) out.add(Pill(tr('spamTab'), icon: 'alert', color: kRed));
  return out;
}

String fmtDate(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}  ${two(d.hour)}:${two(d.minute)}';
}

Future<String?> askText(BuildContext c, String title, {String hint = '', String initial = '', bool number = false}) {
  final ctl = TextEditingController(text: initial);
  return showDialog<String>(
    context: c,
    builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF070B14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: _glassEdge)),
      title: Text(title),
      content: TextField(
        controller: ctl, autofocus: true,
        keyboardType: number ? TextInputType.phone : TextInputType.text,
        decoration: InputDecoration(hintText: hint, filled: true, fillColor: _glass, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('cancel'))),
        TextButton(onPressed: () => Navigator.pop(c, ctl.text.trim()), child: Text(tr('save'), style: const TextStyle(color: kBlue))),
      ],
    ),
  );
}

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFF0B1224)));
