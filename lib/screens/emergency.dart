import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  List<Map<String, dynamic>> mine = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final l = await Store.entries('em');
    if (mounted) setState(() => mine = l);
  }

  Widget box(String icon, String name, String number, {Color color = kBlue, VoidCallback? onDelete}) => Tap(
        onTap: () => Native.dial(number),
        onLong: () async {
          await Clipboard.setData(ClipboardData(text: number));
          if (mounted) toast(context, tr('copied'));
        },
        child: Glass(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: color.withOpacity(.18), borderRadius: BorderRadius.circular(13), border: Border.all(color: color.withOpacity(.4))), child: Center(child: Ai(icon, size: 22, color: color))),
            const Spacer(),
            if (onDelete != null) Tap(radius: 14, onTap: onDelete, child: const Padding(padding: EdgeInsets.all(4), child: Ai('trash', size: 18, color: kRed))),
          ]),
          const Spacer(),
          Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 2),
          Text(number, textDirection: TextDirection.ltr, style: TextStyle(color: color, fontSize: 22, fontVariations: const [FontVariation('wght', 800)])),
        ])),
      );

  Widget grid(List<Widget> kids) => GridView.count(
        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2,
        mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.35, children: kids,
      );

  Widget title(String t, String icon) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
        child: Row(children: [Ai(icon, size: 18, color: kBlue), const SizedBox(width: 8), Text(t, style: const TextStyle(color: kBlue, fontWeight: FontWeight.w800, fontSize: 15))]),
      );

  @override
  Widget build(BuildContext context) {
    final ar = isAr;
    bool match(String a, String b, String n) => q.isEmpty || a.contains(q) || b.toLowerCase().contains(q) || n.contains(q);
    final myItems = mine.where((e) => match(e['label'] as String, e['label'] as String, e['number'] as String)).toList();
    return Column(children: [
      Hdr(tr('emergency'), actions: [
        Tap(radius: 16, onTap: () async {
          final nm = await askText(context, tr('addEmNumber'), hint: tr('label'));
          if (nm == null || nm.isEmpty || !context.mounted) return;
          final n = await askText(context, tr('number'), hint: tr('number'), number: true);
          if (n != null && n.isNotEmpty) { await Store.put('em', digits(n), nm); load(); }
        }, child: const Padding(padding: EdgeInsets.all(8), child: Ai('plus', size: 26, color: kBlue))),
      ]),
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
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          if (myItems.isNotEmpty) ...[
            title(tr('myNumbers'), 'star'),
            grid([for (final e in myItems) box('star', e['label'] as String, e['number'] as String, onDelete: () async { await Store.del('em', e['number'] as String); load(); })]),
          ],
          for (final g in kEmergency) ...() {
            final items = g.items.where((i) => match(i[0], i[1], i[2])).toList();
            if (items.isEmpty) return <Widget>[];
            return <Widget>[
              title(g.title[ar ? 0 : 1], g.icon),
              grid([for (final i in items) box(i[3], i[ar ? 0 : 1], i[2], color: g.id == 'general' ? kRed : kBlue)]),
            ];
          }(),
        ]),
      ),
    ]);
  }
}
