import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../phone_info.dart';
import '../store.dart';
import '../ui.dart';
import 'number_page.dart';

class DialerPage extends StatefulWidget {
  const DialerPage({super.key});
  @override
  State<DialerPage> createState() => _DialerPageState();
}

class _DialerPageState extends State<DialerPage> {
  String num = '';
  @override
  void initState() {
    super.initState();
    Native.call<String>('initialNumber').then((v) {
      if (v != null && v.isNotEmpty && mounted) setState(() => num = v);
    });
    Store.rev.addListener(_r);
  }

  void _r() => mounted ? setState(() {}) : null;
  @override
  void dispose() {
    Store.rev.removeListener(_r);
    super.dispose();
  }

  void add(String d) {
    HapticFeedback.selectionClick();
    setState(() => num += d);
  }

  List<MapEntry<String, String>> get matches {
    if (num.length < 2) return [];
    final q = norm(num);
    return Store.names.entries.where((e) => e.key.contains(q)).take(3).toList();
  }

  @override
  Widget build(BuildContext context) {
    final name = num.isEmpty ? null : Store.nameOf(num);
    return Column(children: [
      Hdr(tr('app'), actions: const [Ai('logo', size: 30, color: kBlue)]),
      Expanded(
        child: ListView(padding: const EdgeInsets.symmetric(horizontal: 18), children: [
          const SizedBox(height: 6),
          Glass(
            blur: true, radius: 26, padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
            child: Column(children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(num.isEmpty ? tr('dialHint') : num, textAlign: TextAlign.center,
                    style: TextStyle(fontSize: num.length > 12 ? 26 : 34, color: num.isEmpty ? kMuted : kText, fontVariations: const [FontVariation('wght', 600)])),
              ),
              if (name != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(name, style: const TextStyle(color: kBlue, fontSize: 16, fontWeight: FontWeight.w600))),
              if (num.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Tap(
                    radius: 14,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NumberPage(number: num))),
                    child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: infoChips(num)),
                  ),
                ),
            ]),
          ),
          for (final m in matches)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Tap(
                onTap: () => setState(() => num = m.key),
                child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
                  const Ai('user', size: 20, color: kBlue), const SizedBox(width: 10),
                  Expanded(child: Text(m.value)),
                  Directionality(textDirection: TextDirection.ltr, child: Text(m.key, style: const TextStyle(color: kMuted))),
                ])),
              ),
            ),
          const SizedBox(height: 14),
          for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['*', '0', '#']])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                for (final k in row)
                  Tap(
                    radius: 40, onTap: () => add(k), onLong: k == '0' ? () => add('+') : null,
                    child: Container(
                      width: 74, height: 74, alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x0FFFFFFF), border: Border.all(color: const Color(0x1FFFFFFF))),
                      child: Text(k, style: const TextStyle(fontSize: 28, fontVariations: [FontVariation('wght', 500)])),
                    ),
                  ),
              ]),
            ),
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            Tap(radius: 30, onTap: () async {
              final t = digits(await clipText());
              if (t.isNotEmpty) setState(() => num = t);
            }, child: Padding(padding: const EdgeInsets.all(18), child: Ai('clipboard', size: 26, color: kMuted))),
            Tap(
              radius: 40,
              onTap: num.isEmpty ? null : () => Native.dial(num),
              child: Container(
                width: 74, height: 74, alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [kBlue, kBlueDeep])),
                child: const Ai('phone', size: 32, color: Colors.white),
              ),
            ),
            Tap(
              radius: 30,
              onTap: () => setState(() { if (num.isNotEmpty) num = num.substring(0, num.length - 1); }),
              onLong: () => setState(() => num = ''),
              child: const Padding(padding: EdgeInsets.all(18), child: Ai('backspace', size: 26, color: kMuted)),
            ),
          ]),
          const SizedBox(height: 18),
        ]),
      ),
    ]);
  }
}
