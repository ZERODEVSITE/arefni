import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../phone_info.dart';
import '../store.dart';
import '../ui.dart';
import 'dnd.dart';
import 'number_page.dart';
import 'pages.dart';

class ShieldPage extends StatefulWidget {
  const ShieldPage({super.key});
  @override
  State<ShieldPage> createState() => _ShieldPageState();
}

class _ShieldPageState extends State<ShieldPage> {
  int tab = 0;
  static const tabs = [['block', 'blockedTab', 'ban'], ['prefix', 'prefixTab', 'filter'], ['spam', 'spamTab', 'alert'], ['white', 'whiteTab', 'checkCircle'], ['log', 'logTab', 'list'], ['wangiri', 'wangiriTab', 'phoneMissed']];

  @override
  Widget build(BuildContext context) {
    final s = Store.settings;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Column(children: [
        Hdr(tr('shield'), actions: const [Ai('shieldCheck', size: 30, color: kBlue)]),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), child: Column(children: [
            SwitchRow(icon: 'eyeOff', title: tr('blockHidden'), value: s.b('hidden'), onChanged: (v) => s.set('hidden', v)),
            SwitchRow(icon: 'userPlus', title: tr('blockNotContacts'), value: s.b('notContacts'), onChanged: (v) => s.set('notContacts', v)),
            SwitchRow(icon: 'globe', title: tr('blockForeign'), value: s.b('foreign'), onChanged: (v) => s.set('foreign', v)),
            SwitchRow(icon: 'alert', title: tr('blockSpam'), value: s.b('spamBlock'), onChanged: (v) => s.set('spamBlock', v)),
            SwitchRow(icon: 'headset', title: tr('blockService'), sub: tr('blockServiceSub'), value: s.b('service'), onChanged: (v) => s.set('service', v)),
            SwitchRow(icon: 'bell', title: tr('notifyBlocked'), value: s.b('notifyBlocked'), onChanged: (v) => s.set('notifyBlocked', v)),
            Padding(padding: const EdgeInsets.only(top: 4, bottom: 6), child: Tap(
              radius: 16, onTap: () => openDnd(context),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: dndNow() ? const Color(0x333B82F6) : const Color(0x0FFFFFFF), border: Border.all(color: dndNow() ? kBlue : const Color(0x1FFFFFFF))),
                child: Row(children: [
                  Ai(dndNow() ? 'moonStars' : 'moon', size: 24, color: dndNow() ? kBlue : kMuted), const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('dnd'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(dndNow() ? tr('dndActiveNow') : (s.b('dnd') ? '${fmtMin(s.i('dndStart'))}  -  ${fmtMin(s.i('dndEnd'))}' : tr('dndInactive')), style: const TextStyle(color: kMuted, fontSize: 12)),
                  ])),
                  Ai(isAr ? 'chevL' : 'chevR', size: 18, color: kMuted),
                ]),
              ),
            )),
          ])),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
            for (var i = 0; i < tabs.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Tap(radius: 20, onTap: () => setState(() => tab = i), child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: tab == i ? const Color(0x333B82F6) : const Color(0x0FFFFFFF), border: Border.all(color: tab == i ? kBlue : const Color(0x1FFFFFFF))),
                  child: Row(children: [Ai(tabs[i][2], size: 16, color: tab == i ? kBlue : kMuted), const SizedBox(width: 6), Text(tr(tabs[i][1]), style: TextStyle(color: tab == i ? kBlue : kText, fontWeight: FontWeight.w600))]),
                )),
              ),
          ]),
        ),
        Expanded(child: KeyedSubtree(key: ValueKey(tab), child: (tab == 4 || tab == 5) ? LogList(onlyWangiri: tab == 5) : EntryList(kind: tabs[tab][0]))),
      ]),
    );
  }
}


class EntryList extends StatefulWidget {
  final String kind;
  const EntryList({super.key, required this.kind});
  @override
  State<EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<EntryList> {
  List<Map<String, dynamic>> items = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final l = await Store.entries(widget.kind);
    if (mounted) setState(() => items = l);
  }

  @override
  Widget build(BuildContext context) {
    final prefix = widget.kind == 'prefix';
    return Stack(children: [
      items.isEmpty ? const Empty() : ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 90), itemCount: items.length,
        itemBuilder: (_, i) {
          final e = items[i];
          final num = e['number'] as String;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Tap(
              onTap: prefix ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => NumberPage(number: num))).then((_) => load()),
              child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
                Ai(prefix ? 'filter' : 'phone', size: 20, color: kBlue), const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Directionality(textDirection: TextDirection.ltr, child: Text(prefix ? '$num*' : num, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
                  if ((e['label'] as String?)?.isNotEmpty ?? false) Text(e['label'] as String, style: const TextStyle(color: kMuted, fontSize: 12)),
                ])),
                Tap(radius: 18, onTap: () async { await Store.del(widget.kind, num); load(); }, child: const Padding(padding: EdgeInsets.all(8), child: Ai('trash', size: 20, color: kRed))),
              ])),
            ),
          );
        },
      ),
      Positioned(
        bottom: 16, right: 18, left: 18,
        child: Row(children: [
          GButton(icon: 'clipboard', label: tr('importList'), onTap: () async {
            final t = await askText(context, tr('importListHint'), hint: '0100..., 0111...', number: false, initial: await clipText());
            if (t == null || t.isEmpty) return;
            final n = await Store.bulkAdd(widget.kind, t);
            if (context.mounted) toast(context, '${tr('added')}: $n');
            load();
          }),
          const SizedBox(width: 8),
          GButton(icon: 'copy', label: tr('exportList'), onTap: () async {
            await Clipboard.setData(ClipboardData(text: items.map((e) => e['number']).join('\n')));
            if (context.mounted) toast(context, tr('copied'));
          }),
          const Spacer(),
          GButton(icon: 'plus', label: tr('add'), primary: true, onTap: () async {
            final v = await askText(context, tr('add'), hint: prefix ? tr('prefixHint') : tr('number'), number: true);
            if (v == null || digits(v).isEmpty) return;
            await Store.put(widget.kind, prefix ? digits(v) : norm(v));
            load();
          }),
        ]),
      ),
    ]);
  }
}

class LogList extends StatefulWidget {
  final bool onlyWangiri;
  const LogList({super.key, required this.onlyWangiri});
  @override
  State<LogList> createState() => _LogListState();
}

class _LogListState extends State<LogList> {
  List<dynamic> items = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final raw = await Native.call<String>('blockedLog');
    final l = jsonDecode(raw ?? '[]') as List;
    if (mounted) setState(() => items = widget.onlyWangiri ? l.where((e) => e['r'] == 'wangiri').toList() : l);
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: items.isEmpty ? const Empty() : ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8), itemCount: items.length,
            itemBuilder: (_, i) {
              final e = items[i];
              final n = e['n'] as String;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Tap(
                  onTap: n.isEmpty ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => NumberPage(number: n))),
                  child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
                    const Ai('shieldCheck', size: 20, color: kBlue), const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Directionality(textDirection: TextDirection.ltr, child: Text(n.isEmpty ? tr('hiddenNum') : n, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
                      Text('${tr('r_${e['r']}')}  |  ${fmtDate(e['t'] as int)}', style: const TextStyle(color: kMuted, fontSize: 12)),
                    ])),
                  ])),
                ),
              );
            },
          ),
        ),
        if (items.isNotEmpty) Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GButton(icon: 'trash', label: tr('clear'), onTap: () async { await Native.call('clearBlockedLog'); load(); }),
        ),
      ]);
}
