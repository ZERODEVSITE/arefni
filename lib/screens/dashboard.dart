import 'dart:convert';
import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../phone_info.dart';
import '../store.dart';
import '../tiles.dart';
import '../ui.dart';
import 'number_page.dart';
import 'pages.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<Map<String, dynamic>> recent = [];
  int blocked = 0;

  @override
  void initState() {
    super.initState();
    load();
    Store.rev.addListener(_r);
  }

  void _r() => mounted ? setState(() {}) : null;
  @override
  void dispose() {
    Store.rev.removeListener(_r);
    super.dispose();
  }

  Future<void> load() async {
    final l = await Native.list('callLog', {'limit': 6});
    final b = await Native.call<String>('blockedLog') ?? '[]';
    if (mounted) setState(() { recent = l; blocked = (jsonDecode(b) as List).length; });
  }

  List<String> get tileIds {
    final order = Store.settings.list('tilesOrder');
    final hidden = Store.settings.list('tilesHidden');
    final all = [...order.where(kTileDefs.containsKey), ...kTileDefs.keys.where((k) => !order.contains(k))];
    return all.where((k) => !hidden.contains(k)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final compact = Store.settings.b('compact');
    return RefreshIndicator(
      onRefresh: () async { await Store.loadContacts(); await Store.refreshRoles(); await load(); },
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
        Row(children: [
          const Logo(size: 54), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('app'), style: const TextStyle(fontSize: 26, fontVariations: [FontVariation('wght', 800)])),
            Text(tr('tagline'), style: const TextStyle(color: kMuted, fontSize: 12)),
          ])),
          Tap(radius: 16, onTap: () => openPage(context, 'settings'), child: const Padding(padding: EdgeInsets.all(8), child: Ai('sliders', size: 24))),
        ]),
        const SizedBox(height: 14),
        Tap(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchPage())),
          child: Glass(blur: true, radius: 20, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), child: Row(children: [
            const Ai('search', size: 22, color: kMuted), const SizedBox(width: 10),
            Expanded(child: Text(tr('searchAll'), style: const TextStyle(color: kMuted))),
          ])),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<Map<String, dynamic>>(
          valueListenable: Store.roles,
          builder: (_, r, __) {
            if (r.isEmpty || r['dialer'] == true) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Glass(tint: const Color(0x22EF4444), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [const Ai('alert', size: 20, color: kRed), const SizedBox(width: 8), Expanded(child: Text(tr('bannerDialer'), style: const TextStyle(fontWeight: FontWeight.w700)))]),
                const SizedBox(height: 4),
                Text(tr('bannerDialerSub'), style: const TextStyle(color: kMuted, fontSize: 12)),
                const SizedBox(height: 10),
                GButton(icon: 'phone', label: tr('setDialer'), primary: true, onTap: () => Native.call('requestRole', 'android.app.role.DIALER')),
              ])),
            );
          },
        ),
        Row(children: [
          _stat('ban', tr('blockedCount'), '$blocked'), const SizedBox(width: 10),
          _stat('book', tr('contacts'), '${Store.names.length}'), const SizedBox(width: 10),
          _stat('shieldCheck', tr('protection'), Store.settings.b('dnd') ? tr('dndShort') : tr('on')),
        ]),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: compact ? 3 : 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: compact ? 1.0 : 1.45,
          children: [
            for (final id in tileIds)
              Tap(
                onTap: () => openPage(context, id),
                child: Glass(padding: EdgeInsets.all(compact ? 10 : 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: compact ? 36 : 44, height: compact ? 36 : 44,
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0x553B82F6), Color(0x221D4ED8)]), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0x443B82F6))),
                    child: Center(child: Ai(kTileDefs[id]!.icon, size: compact ? 20 : 24, color: kBlue)),
                  ),
                  const Spacer(),
                  Text(tr(kTileDefs[id]!.title), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: compact ? 13 : 16)),
                ])),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (recent.isNotEmpty) ...[
          Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text(tr('recentCallers'), style: const TextStyle(color: kBlue, fontWeight: FontWeight.w700))),
          for (final c in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tap(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NumberPage(number: c['number'] as String))),
                child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
                  Ai(c['type'] == 3 ? 'phoneMissed' : c['type'] == 2 ? 'phoneOut' : 'phoneIn', size: 20, color: c['type'] == 3 ? kRed : kBlue),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(Store.nameOf(c['number'] as String) ?? ((c['number'] as String).isEmpty ? tr('hiddenNum') : c['number'] as String), textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Padding(padding: const EdgeInsets.only(top: 4), child: Wrap(spacing: 5, runSpacing: 4, children: infoChips(c['number'] as String))),
                  ])),
                  Text(fmtDate(c['date'] as int), style: const TextStyle(color: kMuted, fontSize: 11)),
                ])),
              ),
            ),
        ],
      ]),
    );
  }

  Widget _stat(String icon, String label, String v) => Expanded(
        child: Glass(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8), child: Column(children: [
          Ai(icon, size: 20, color: kBlue), const SizedBox(height: 4),
          Text(v, style: const TextStyle(fontSize: 18, fontVariations: [FontVariation('wght', 700)])),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 10.5)),
        ])),
      );
}

/// Global search: contacts, call log numbers, notes, and a direct number lookup (offline).
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  String q = '';
  List<Map<String, dynamic>> log = [], notes = [];
  @override
  void initState() {
    super.initState();
    () async {
      final l = await Native.list('callLog', {'limit': 1000});
      final n = await Store.entries('note');
      if (mounted) setState(() { log = l; notes = n; });
    }();
  }

  Widget row(String icon, String title, String sub, String number) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Tap(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NumberPage(number: number))),
          child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
            Ai(icon, size: 20, color: kBlue), const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (sub.isNotEmpty) Text(sub, style: const TextStyle(color: kMuted, fontSize: 12)),
            ])),
          ])),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ql = q.toLowerCase();
    final dq = digits(q);
    final people = q.isEmpty ? <MapEntry<String, String>>[] : Store.names.entries.where((e) => e.value.toLowerCase().contains(ql) || (dq.isNotEmpty && e.key.contains(norm(dq)))).take(15).toList();
    final nts = q.isEmpty ? [] : notes.where((n) => (n['label'] as String).toLowerCase().contains(ql) || (dq.isNotEmpty && (n['number'] as String).contains(dq))).take(10).toList();
    final seen = <String>{};
    final calls = (dq.length < 3) ? <Map<String, dynamic>>[] : log.where((c) => norm(c['number'] as String).contains(norm(dq)) && seen.add(norm(c['number'] as String))).take(10).toList();
    return Pg(
      title: tr('search'),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            autofocus: true, onChanged: (v) => setState(() => q = v.trim()),
            decoration: InputDecoration(
              hintText: tr('searchAll'), filled: true, fillColor: const Color(0x0FFFFFFF),
              prefixIcon: const Padding(padding: EdgeInsets.all(12), child: Ai('search', size: 20, color: kMuted)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 20), children: [
            if (dq.length >= 3) Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Tap(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NumberPage(number: dq))),
                child: Glass(blur: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('lookupNumber'), style: const TextStyle(color: kBlue, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(dq, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 22, fontVariations: [FontVariation('wght', 700)])),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: infoChips(dq, force: true)),
                ])),
              ),
            ),
            for (final p in people) row('user', p.value, p.key, p.key),
            for (final n in nts) row('note', n['number'] as String, n['label'] as String, n['number'] as String),
            for (final c in calls) row('history', c['number'] as String, fmtDate(c['date'] as int), c['number'] as String),
            if (q.isNotEmpty && people.isEmpty && nts.isEmpty && calls.isEmpty && dq.length < 3) const Padding(padding: EdgeInsets.only(top: 60), child: Empty(icon: 'search')),
          ]),
        ),
      ]),
    );
  }
}
