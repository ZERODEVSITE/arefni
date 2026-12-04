import 'package:flutter/material.dart';
import '../emergency_data.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';

class EmergencyPage extends StatefulWidget {
  const EmergencyPage({super.key});
  @override
  State<EmergencyPage> createState() => _EmergencyPageState();
}

class _EmergencyPageState extends State<EmergencyPage> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final ar = isAr;
    return Column(children: [
      Hdr(tr('emergency'), actions: const [Ai('siren', size: 30, color: kRed)]),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
          decoration: InputDecoration(
            hintText: tr('emSearch'), filled: true, fillColor: const Color(0x0FFFFFFF),
            prefixIcon: const Padding(padding: EdgeInsets.all(12), child: Ai('search', size: 20, color: kMuted)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
        ),
      ),
      Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 0), child: Align(alignment: AlignmentDirectional.centerStart, child: Text(tr('emNote'), style: const TextStyle(color: kMuted, fontSize: 12)))),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
          for (final g in kEmergency) ...() {
            final items = g.items.where((i) => q.isEmpty || i[0].contains(q) || i[1].toLowerCase().contains(q) || i[2].contains(q)).toList();
            if (items.isEmpty) return <Widget>[];
            return <Widget>[
              Padding(padding: const EdgeInsets.fromLTRB(6, 12, 6, 6), child: Text(g.title[ar ? 0 : 1], style: const TextStyle(color: kBlue, fontWeight: FontWeight.w700, fontSize: 14))),
              for (final i in items) Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Tap(
                  onTap: () => Native.dial(i[2]),
                  child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Row(children: [
                    Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0x223B82F6), borderRadius: BorderRadius.circular(14)), child: Center(child: Ai(i[3], size: 22, color: kBlue))),
                    const SizedBox(width: 12),
                    Expanded(child: Text(i[ar ? 0 : 1], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
                    Directionality(textDirection: TextDirection.ltr, child: Text(i[2], style: const TextStyle(color: kBlue, fontSize: 20, fontVariations: [FontVariation('wght', 700)]))),
                    const SizedBox(width: 8),
                    const Ai('phone', size: 20, color: kBlue),
                  ])),
                ),
              ),
            ];
          }(),
        ]),
      ),
    ]);
  }
}
