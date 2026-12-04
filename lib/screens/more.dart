import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../icons/ai.dart';
import '../icons/icon_data.dart';
import '../l10n.dart';
import '../phone_info.dart';
import '../store.dart';
import '../ui.dart';
import 'number_page.dart';
import 'settings.dart';

void _go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

class MorePage extends StatelessWidget {
  const MorePage({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
        Hdr(tr('more')),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: [
            NavTile(icon: 'book', title: tr('contacts'), onTap: () => _go(context, const ContactsPage())),
            NavTile(icon: 'wave', title: tr('recordings'), sub: tr('folderNote'), onTap: () => _go(context, const RecordingsPage())),
            NavTile(icon: 'sms', title: tr('smsScan'), onTap: () => _go(context, const SmsScanPage())),
            NavTile(icon: 'chart', title: tr('stats'), onTap: () => _go(context, const StatsPage())),
            NavTile(icon: 'upload', title: tr('backup'), sub: tr('backupNote'), onTap: () => _go(context, const BackupPage())),
            NavTile(icon: 'star', title: tr('iconLib'), sub: '${kIcons.length}', onTap: () => _go(context, const IconGallery())),
            NavTile(icon: 'sliders', title: tr('settings'), onTap: () => _go(context, const SettingsPage())),
          ]),
        ),
      ]);
}

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});
  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final l = Store.names.entries.where((e) => q.isEmpty || e.value.toLowerCase().contains(q) || e.key.contains(q)).toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return Pg(
      title: tr('contacts'),
      actions: [Tap(radius: 14, onTap: () async { await Store.loadContacts(); setState(() {}); }, child: const Padding(padding: EdgeInsets.all(6), child: Ai('refresh', size: 22)))],
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
            decoration: InputDecoration(hintText: tr('search'), filled: true, fillColor: const Color(0x0FFFFFFF),
                prefixIcon: const Padding(padding: EdgeInsets.all(12), child: Ai('search', size: 20, color: kMuted)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
          ),
        ),
        Expanded(
          child: l.isEmpty ? const Empty(icon: 'book') : ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16), itemCount: l.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tap(
                onTap: () => _go(context, NumberPage(number: l[i].key)),
                child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
                  const Ai('user', size: 22, color: kBlue), const SizedBox(width: 12),
                  Expanded(child: Text(l[i].value, style: const TextStyle(fontWeight: FontWeight.w600))),
                  Directionality(textDirection: TextDirection.ltr, child: Text(l[i].key, style: const TextStyle(color: kMuted, fontSize: 13))),
                ])),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class RecordingsPage extends StatefulWidget {
  const RecordingsPage({super.key});
  @override
  State<RecordingsPage> createState() => _RecordingsPageState();
}

class _RecordingsPageState extends State<RecordingsPage> {
  List<Map<String, dynamic>> items = [];
  String? playing;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    Native.call('stopPlay');
    super.dispose();
  }

  Future<void> load() async {
    final l = await Native.list('recordings');
    if (mounted) setState(() => items = l);
  }

  @override
  Widget build(BuildContext context) => Pg(
        title: tr('recordings'),
        child: items.isEmpty ? const Empty(icon: 'wave') : ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 16), itemCount: items.length,
          itemBuilder: (_, i) {
            final r = items[i];
            final path = r['path'] as String;
            final on = playing == path;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Glass(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(children: [
                Tap(radius: 24, onTap: () async {
                  if (on) { await Native.call('stopPlay'); setState(() => playing = null); }
                  else { await Native.call('play', path); setState(() => playing = path); }
                }, child: Padding(padding: const EdgeInsets.all(8), child: Ai(on ? 'stop' : 'play', size: 24, color: kBlue))),
                const SizedBox(width: 6),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(fmtDate(r['date'] as int), style: const TextStyle(fontWeight: FontWeight.w600)),
                  Directionality(textDirection: TextDirection.ltr, child: Text('${(r['name'] as String).split('_').skip(2).join('_').replaceAll('.m4a', '')}  |  ${((r['size'] as int) / 1024).round()} KB', style: const TextStyle(color: kMuted, fontSize: 12))),
                ])),
                Tap(radius: 20, onTap: () async { await Native.call('deleteRecording', path); load(); }, child: const Padding(padding: EdgeInsets.all(8), child: Ai('trash', size: 20, color: kRed))),
              ])),
            );
          },
        ),
      );
}

class SmsScanPage extends StatefulWidget {
  const SmsScanPage({super.key});
  @override
  State<SmsScanPage> createState() => _SmsScanPageState();
}

class _SmsScanPageState extends State<SmsScanPage> {
  List<Map<String, dynamic>> flagged = [];
  bool loading = true;
  static final _kw = RegExp(r'(عرض|خصم|اشترك|ربحت|جائزة|مجاني|كود الخصم|offer|promo|win|free|discount|sale)', caseSensitive: false);
  @override
  void initState() {
    super.initState();
    scan();
  }

  Future<void> scan() async {
    await Native.perms(['android.permission.READ_SMS']);
    final l = await Native.list('sms', {'limit': 400});
    final out = <Map<String, dynamic>>[];
    for (final m in l) {
      final a = m['address'] as String, b = m['body'] as String;
      final reasons = <String>[];
      if (a.isNotEmpty && RegExp(r'[A-Za-z]').hasMatch(a)) reasons.add('reasonAlpha');
      if (_kw.hasMatch(b)) reasons.add('reasonKeyword');
      if (RegExp(r'https?://|www\.', caseSensitive: false).hasMatch(b)) reasons.add('reasonLink');
      if (reasons.isNotEmpty && Store.nameOf(a) == null) out.add({...m, 'reasons': reasons});
    }
    if (mounted) setState(() { flagged = out; loading = false; });
  }

  @override
  Widget build(BuildContext context) => Pg(
        title: tr('smsScan'),
        child: loading ? const Center(child: CircularProgressIndicator()) : Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Row(children: [const Ai('info', size: 16, color: kMuted), const SizedBox(width: 6), Expanded(child: Text(tr('smsNote'), style: const TextStyle(color: kMuted, fontSize: 12)))])),
          Expanded(
            child: flagged.isEmpty ? const Empty(icon: 'sms') : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), itemCount: flagged.length,
              itemBuilder: (_, i) {
                final m = flagged[i];
                final a = m['address'] as String;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Directionality(textDirection: TextDirection.ltr, child: Text(a, style: const TextStyle(fontWeight: FontWeight.w700)))),
                      if (digits(a).isNotEmpty) Tap(radius: 16, onTap: () async { await Store.put('spam', norm(a)); if (mounted) toast(context, tr('done')); }, child: const Padding(padding: EdgeInsets.all(6), child: Ai('alert', size: 20, color: kRed))),
                    ]),
                    const SizedBox(height: 4),
                    Text(m['body'] as String, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: [for (final r in (m['reasons'] as List)) Pill(tr(r as String), icon: 'tag')]),
                  ])),
                );
              },
            ),
          ),
        ]),
      );
}

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});
  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  List<Map<String, dynamic>> log = [];
  int blockedCount = 0;
  @override
  void initState() {
    super.initState();
    () async {
      final l = await Native.list('callLog', {'limit': 2000});
      final b = await Native.call<String>('blockedLog') ?? '[]';
      if (mounted) setState(() { log = l; blockedCount = RegExp('"r"').allMatches(b).length; });
    }();
  }

  @override
  Widget build(BuildContext context) {
    final hours = List<int>.filled(24, 0);
    final freq = <String, int>{};
    var secs = 0;
    for (final c in log) {
      hours[DateTime.fromMillisecondsSinceEpoch(c['date'] as int).hour]++;
      final n = norm(c['number'] as String);
      if (n.isNotEmpty) freq[n] = (freq[n] ?? 0) + 1;
      secs += (c['duration'] as int);
    }
    final top = freq.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final mx = hours.fold<int>(1, (a, b) => b > a ? b : a);
    Widget stat(String icon, String label, String v) => Expanded(
          child: Glass(child: Column(children: [Ai(icon, size: 22, color: kBlue), const SizedBox(height: 6), Text(v, style: const TextStyle(fontSize: 22, fontVariations: [FontVariation('wght', 700)])), Text(label, textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 11))])),
        );
    return Pg(
      title: tr('stats'),
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 20), children: [
        Row(children: [
          stat('phone', tr('totalCalls'), '${log.length}'), const SizedBox(width: 8),
          stat('ban', tr('blockedCount'), '$blockedCount'), const SizedBox(width: 8),
          stat('clock', tr('talkTime'), '${secs ~/ 60}'),
        ]),
        const SizedBox(height: 14),
        Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('byHour'), style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: Directionality(textDirection: TextDirection.ltr, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var h = 0; h < 24; h++) Expanded(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(height: 4 + 90.0 * hours[h] / mx, decoration: BoxDecoration(color: hours[h] == mx ? kBlue : const Color(0x663B82F6), borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 4),
                  Text(h % 6 == 0 ? '$h' : '', style: const TextStyle(fontSize: 9, color: kMuted)),
                ]),
              )),
            ])),
          ),
        ])),
        const SizedBox(height: 14),
        Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('topNumbers'), style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 8),
          for (final e in top.take(5)) Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(child: Text(Store.nameOf(e.key) ?? e.key)),
              Pill('${e.value}', icon: 'phone'),
            ]),
          ),
        ])),
      ]),
    );
  }
}

class BackupPage extends StatelessWidget {
  const BackupPage({super.key});
  @override
  Widget build(BuildContext context) => Pg(
        title: tr('backup'),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('backupNote'), style: const TextStyle(color: kMuted)), const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              GButton(icon: 'download', label: tr('exportBackup'), primary: true, onTap: () async {
                final p = await Native.call<String>('writeBackup', await Store.exportJson());
                if (context.mounted) toast(context, p ?? tr('failed'));
              }),
              GButton(icon: 'copy', label: tr('copyBackup'), onTap: () async {
                await Clipboard.setData(ClipboardData(text: await Store.exportJson()));
                if (context.mounted) toast(context, tr('done'));
              }),
              GButton(icon: 'clipboard', label: tr('importClip'), onTap: () async {
                final ok = await Store.importJson(await clipText());
                if (context.mounted) toast(context, ok ? tr('done') : tr('failed'));
              }),
              GButton(icon: 'upload', label: tr('importFile'), onTap: () async {
                final t = await Native.call<String>('readBackup');
                final ok = t != null && await Store.importJson(t);
                if (context.mounted) toast(context, ok ? tr('done') : tr('failed'));
              }),
            ]),
          ])),
        ]),
      );
}

class IconGallery extends StatelessWidget {
  const IconGallery({super.key});
  @override
  Widget build(BuildContext context) {
    final keys = kIcons.keys.toList();
    return Pg(
      title: tr('iconLib'),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 20), itemCount: keys.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: .85),
        itemBuilder: (_, i) => Glass(padding: const EdgeInsets.all(6), radius: 16, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Ai(keys[i], size: 28, color: kBlue), const SizedBox(height: 6),
          Text(keys[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: kMuted)),
        ])),
      ),
    );
  }
}
