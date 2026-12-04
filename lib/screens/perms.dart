import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';

class PermsPage extends StatefulWidget {
  const PermsPage({super.key});
  @override
  State<PermsPage> createState() => _PermsPageState();
}

class _PermsPageState extends State<PermsPage> with WidgetsBindingObserver {
  Map<String, bool> st = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) load();
  }

  Future<void> load() async {
    final r = await Native.call<Map<dynamic, dynamic>>('permStatus', {'perms': allPerms});
    await Store.refreshRoles();
    if (mounted) setState(() => st = {for (final e in (r ?? {}).entries) e.key as String: e.value == true});
  }

  Widget row(String icon, String title, String sub, bool ok, String btn, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Row(children: [
          Ai(icon, size: 24, color: ok ? kBlue : kMuted), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(sub, style: const TextStyle(color: kMuted, fontSize: 11.5)),
          ])),
          const SizedBox(width: 8),
          ok ? const Pill('OK', icon: 'check', color: Color(0xFF22C55E)) : GButton(icon: 'key', label: btn, onTap: onTap),
        ])),
      );

  @override
  Widget build(BuildContext context) {
    final roles = Store.roles.value;
    const icons = {'perm_contacts': 'book', 'perm_calllog': 'history', 'perm_phone': 'phone', 'perm_mic': 'mic', 'perm_sms': 'sms', 'perm_notif': 'bell', 'perm_bt': 'bluetooth'};
    return Pg(
      title: tr('permCenter'),
      actions: [Tap(radius: 14, onTap: load, child: const Padding(padding: EdgeInsets.all(6), child: Ai('refresh', size: 22)))],
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text(tr('permIntro'), style: const TextStyle(color: kMuted, fontSize: 12.5))),
        Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 6), child: Text(tr('rolesTitle'), style: const TextStyle(color: kBlue, fontWeight: FontWeight.w700))),
        row('phone', tr('roleDialer'), tr('roleDialerSub'), roles['dialer'] == true, tr('setDefault'), () => Native.call('requestRole', 'android.app.role.DIALER')),
        row('shieldCheck', tr('roleScreen'), tr('roleScreenSub'), roles['screening'] == true, tr('setDefault'), () => Native.call('requestRole', 'android.app.role.CALL_SCREENING')),
        row('sms', tr('roleSms'), tr('roleSmsSub'), roles['sms'] == true, tr('setDefault'), () => Native.call('requestRole', 'android.app.role.SMS')),
        row('battery', tr('batteryOpt'), tr('batteryOptSub'), roles['battery'] == true, tr('allow'), () => Native.call('openBattery')),
        if (roles['fullScreen'] == false) row('layout', tr('fullScreen'), tr('fullScreenSub'), false, tr('allow'), () => Native.call('openFullScreen')),
        Padding(padding: const EdgeInsets.fromLTRB(4, 14, 4, 6), child: Text(tr('permsTitle'), style: const TextStyle(color: kBlue, fontWeight: FontWeight.w700))),
        for (final e in permNames.entries)
          row(icons[e.key]!, tr(e.key), tr('${e.key}_sub'), e.value.every((p) => st[p] == true), tr('allow'), () async { await Native.perms(e.value); load(); }),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: GButton(icon: 'checkCircle', label: tr('grantAll'), primary: true, onTap: () async { await Native.perms(allPerms); await Store.loadContacts(); load(); })),
          const SizedBox(width: 8),
          Expanded(child: GButton(icon: 'gear', label: tr('appSettings'), onTap: () => Native.call('openAppSettings'))),
        ]),
      ]),
    );
  }
}
