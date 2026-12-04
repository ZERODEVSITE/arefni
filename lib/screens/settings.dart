import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _time(BuildContext c, String key) async {
    final m = Store.settings.i(key);
    final t = await showTimePicker(context: c, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (t != null) await Store.settings.set(key, t.hour * 60 + t.minute);
  }

  String _fmt(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

  Widget _card(String icon, String title, List<Widget> kids) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Ai(icon, size: 20, color: kBlue), const SizedBox(width: 8), Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))]),
          const SizedBox(height: 8), ...kids,
        ])),
      );

  @override
  Widget build(BuildContext context) {
    final s = Store.settings;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Pg(
        title: tr('settings'),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          _card('globe', tr('language'), [
            Row(children: [
              for (final l in const ['ar', 'en']) Expanded(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Tap(radius: 16, onTap: () => s.set('lang', l), child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12), alignment: Alignment.center,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: s.lang == l ? const Color(0x333B82F6) : const Color(0x0FFFFFFF), border: Border.all(color: s.lang == l ? kBlue : const Color(0x1FFFFFFF))),
                  child: Text(tr(l == 'ar' ? 'arabic' : 'english'), style: TextStyle(fontWeight: FontWeight.w700, color: s.lang == l ? kBlue : kText)),
                )),
              )),
            ]),
          ]),
          _card('lock', tr('permissions'), [
            GButton(icon: 'checkCircle', label: tr('grantAll'), primary: true, onTap: () async {
              final ok = await Native.perms(allPerms);
              await Store.loadContacts();
              if (context.mounted) toast(context, ok ? tr('done') : tr('failed'));
            }),
          ]),
          _card('phone', tr('roles'), [
            Text(tr('rolesNote'), style: const TextStyle(color: kMuted, fontSize: 12)), const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              GButton(icon: 'phone', label: tr('setDialer'), onTap: () => Native.call('requestRole', 'android.app.role.DIALER')),
              GButton(icon: 'shieldCheck', label: tr('setScreening'), onTap: () => Native.call('requestRole', 'android.app.role.CALL_SCREENING')),
            ]),
          ]),
          _card('moon', tr('dnd'), [
            SwitchRow(icon: 'moon', title: tr('dnd'), value: s.b('dnd'), onChanged: (v) => s.set('dnd', v)),
            Row(children: [
              Expanded(child: GButton(icon: 'clock', label: '${tr('dndFrom')}  ${_fmt(s.i('dndStart'))}', onTap: () => _time(context, 'dndStart'))),
              const SizedBox(width: 8),
              Expanded(child: GButton(icon: 'clock', label: '${tr('dndTo')}  ${_fmt(s.i('dndEnd'))}', onTap: () => _time(context, 'dndEnd'))),
            ]),
            SwitchRow(icon: 'user', title: tr('dndContacts'), value: s.b('dndContacts'), onChanged: (v) => s.set('dndContacts', v)),
          ]),
          _card('record', tr('recordCalls'), [
            SwitchRow(icon: 'record', title: tr('recordCalls'), sub: tr('recordNote'), value: s.b('record'), onChanged: (v) async {
              if (v) await Native.perms(['android.permission.RECORD_AUDIO']);
              await s.set('record', v);
            }),
          ]),
          _card('info', tr('about'), [
            Row(children: [const Ai('logo', size: 40, color: kBlue), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('app'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              Text(tr('tagline'), style: const TextStyle(color: kMuted, fontSize: 12)),
            ]))]),
            const SizedBox(height: 10),
            Row(children: [Text('${tr('version')}: ', style: const TextStyle(color: kMuted)), const Text('1.0.0')]),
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
