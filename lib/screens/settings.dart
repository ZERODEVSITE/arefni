import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';
import 'pages.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Widget _card(String icon, String title, List<Widget> kids) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Ai(icon, size: 20, color: kBlue), const SizedBox(width: 8), Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))]),
          const SizedBox(height: 8), ...kids,
        ])),
      );

  Widget _seg(String key, List<String> values, String Function(String) label) {
    final s = Store.settings;
    return Row(children: [
      for (final v in values)
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Tap(radius: 14, onTap: () => s.set(key, v), child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10), alignment: Alignment.center,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: s.s(key) == v ? const Color(0x333B82F6) : const Color(0x0FFFFFFF), border: Border.all(color: s.s(key) == v ? kBlue : const Color(0x1FFFFFFF))),
          child: Text(label(v), textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: s.s(key) == v ? kBlue : kText)),
        )))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.settings;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Pg(
        title: tr('settings'),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
          _card('globe', tr('language'), [_seg('lang', const ['ar', 'en'], (v) => tr(v == 'ar' ? 'arabic' : 'english'))]),
          _card('shieldCheck', tr('protection'), [
            SwitchRow(icon: 'bell', title: tr('notifyBlocked'), value: s.b('notifyBlocked'), onChanged: (v) => s.set('notifyBlocked', v)),
            NavTile(icon: 'moon', title: tr('dnd'), onTap: () => openDnd(context)),
          ]),
          _card('record', tr('recordCalls'), [
            SwitchRow(icon: 'record', title: tr('recordCalls'), sub: tr('recordNote'), value: s.b('record'), onChanged: (v) async {
              if (v) await Native.perms(['android.permission.RECORD_AUDIO']);
              await s.set('record', v);
            }),
            Text(tr('recordWhich'), style: const TextStyle(color: kMuted, fontSize: 12)), const SizedBox(height: 6),
            _seg('recordMode', const ['all', 'unknown', 'contacts'], (v) => tr('rec_$v')),
            const SizedBox(height: 10),
            Text(tr('recordSrc'), style: const TextStyle(color: kMuted, fontSize: 12)), const SizedBox(height: 6),
            _seg('recordSource', const ['comm', 'mic'], (v) => tr('src_$v')),
          ]),
          _card('key', tr('system'), [
            NavTile(icon: 'key', title: tr('permCenter'), onTap: () => openPage(context, 'perms')),
            NavTile(icon: 'palette', title: tr('customize'), onTap: () => openPage(context, 'customize')),
            NavTile(icon: 'upload', title: tr('backup'), onTap: () => openPage(context, 'backup')),
            NavTile(icon: 'lock', title: tr('privacy'), onTap: () => openPage(context, 'privacy')),
          ]),
          _card('info', tr('about'), [
            Row(children: [const Logo(size: 64), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('app'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text(tr('tagline'), style: const TextStyle(color: kMuted, fontSize: 12)),
            ]))]),
            const SizedBox(height: 10),
            Row(children: [Text('${tr('version')}: ', style: const TextStyle(color: kMuted)), const Text('2.0.0')]),
            Row(children: [Text('${tr('developer')}: ', style: const TextStyle(color: kMuted)), const Text('Zero Dev')]),
            Row(children: [Text('${tr('website')}: ', style: const TextStyle(color: kMuted)), Tap(radius: 8, onTap: () => launchUrl(Uri.parse('https://zerodev.site'), mode: LaunchMode.externalApplication), child: const Text('zerodev.site', style: TextStyle(color: kBlue, fontWeight: FontWeight.w600)))]),
            const SizedBox(height: 8),
            Row(children: [const Ai('wifiOff', size: 16, color: kMuted), const SizedBox(width: 6), Expanded(child: Text(tr('offlineNote'), style: const TextStyle(color: kMuted, fontSize: 12)))]),
          ]),
        ]),
      ),
    );
  }
}
