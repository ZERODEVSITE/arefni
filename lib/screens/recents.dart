import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';
import 'number_page.dart';

class RecentsPage extends StatefulWidget {
  const RecentsPage({super.key});
  @override
  State<RecentsPage> createState() => _RecentsPageState();
}

class _RecentsPageState extends State<RecentsPage> {
  List<Map<String, dynamic>> log = [];
  String f = 'all';
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final l = await Native.list('callLog', {'limit': 400});
    if (mounted) setState(() { log = l; loading = false; });
  }

  String kindOf(int t) => t == 1 ? 'incoming' : t == 2 ? 'outgoing' : t == 3 ? 'missed' : (t == 5 || t == 6) ? 'rejected' : 'all';
  String iconOf(int t) => t == 1 ? 'phoneIn' : t == 2 ? 'phoneOut' : t == 3 ? 'phoneMissed' : 'phoneOff';

  @override
  Widget build(BuildContext context) {
    final shown = log.where((c) {
      final k = kindOf(c['type'] as int);
      if (f == 'all') return true;
      if (f == 'unsaved') return Store.nameOf(c['number'] as String) == null;
      return k == f;
    }).toList();
    return Column(children: [
      Hdr(tr('recents'), actions: [Tap(onTap: load, radius: 14, child: const Padding(padding: EdgeInsets.all(6), child: Ai('refresh', size: 22)))]),
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
          for (final k in const ['all', 'missed', 'incoming', 'outgoing', 'rejected', 'unsaved'])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Tap(radius: 20, onTap: () => setState(() => f = k), child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16), alignment: Alignment.center,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: f == k ? const Color(0x333B82F6) : const Color(0x0FFFFFFF), border: Border.all(color: f == k ? kBlue : const Color(0x1FFFFFFF))),
                child: Text(tr(k), style: TextStyle(color: f == k ? kBlue : kText, fontWeight: FontWeight.w600)),
              )),
            ),
        ]),
      ),
      Expanded(
        child: loading ? const Center(child: CircularProgressIndicator()) : shown.isEmpty ? const Empty(icon: 'history') : ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16), itemCount: shown.length,
          itemBuilder: (_, i) {
            final c = shown[i];
            final number = c['number'] as String;
            final t = c['type'] as int;
            final name = Store.nameOf(number);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tap(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NumberPage(number: number))),
                child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Row(children: [
                  Ai(iconOf(t), size: 22, color: t == 3 ? kRed : kBlue), const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Directionality(textDirection: TextDirection.ltr, child: Text(name ?? (number.isEmpty ? tr('hiddenNum') : number), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
                    Text('${tr(kindOf(t))}  |  ${fmtDate(c['date'] as int)}', style: const TextStyle(color: kMuted, fontSize: 12)),
                  ])),
                  if (number.isNotEmpty) Tap(radius: 20, onTap: () => Native.dial(number), child: const Padding(padding: EdgeInsets.all(8), child: Ai('phone', size: 22, color: kBlue))),
                ])),
              ),
            );
          },
        ),
      ),
    ]);
  }
}
