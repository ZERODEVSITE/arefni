import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';
import 'dialer.dart';
import 'emergency.dart';
import 'more.dart';
import 'recents.dart';
import 'shield.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  Future<void> _boot() async {
    if (!Store.settings.b('onboarded')) {
      final go = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF070B14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: const BorderSide(color: Color(0x1FFFFFFF))),
          title: Row(children: [const Ai('logo', size: 30, color: kBlue), const SizedBox(width: 10), Text(tr('onboardTitle'))]),
          content: Text(tr('onboardBody')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('later'))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('start'), style: const TextStyle(color: kBlue))),
          ],
        ),
      );
      await Store.settings.set('onboarded', true);
      if (go == true) {
        await Native.perms(allPerms);
        await Native.call('requestRole', 'android.app.role.DIALER');
      }
    } else {
      await Native.perms(allPerms);
    }
    await Store.loadContacts();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <List<String>>[
      ['keypad', 'dialer'], ['history', 'recents'], ['shieldCheck', 'shield'], ['siren', 'emergency'], ['more', 'more'],
    ];
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: tab, children: const [DialerPage(), RecentsPage(), ShieldPage(), EmergencyPage(), MorePage()]),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: SafeArea(
          top: false,
          child: Glass(
            blur: true, radius: 28, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: Tap(
                    radius: 22, onTap: () => setState(() => tab = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), color: tab == i ? const Color(0x263B82F6) : Colors.transparent),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Ai(tabs[i][0], size: 23, color: tab == i ? kBlue : kMuted),
                        const SizedBox(height: 3),
                        Text(tr(tabs[i][1]), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, color: tab == i ? kBlue : kMuted, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
