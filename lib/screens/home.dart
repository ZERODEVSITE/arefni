import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../store.dart';
import '../tiles.dart';
import '../ui.dart';
import 'messages.dart';
import 'pages.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  int tab = 0;

  List<String> get tabs {
    final l = Store.settings.list('tabs').where(kTabDefs.containsKey).toList();
    return l.length >= 2 ? l.take(5).toList() : ['home', 'dialer', 'recents', 'messages', 'shield'];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Store.intent.addListener(_onIntent);
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Store.intent.removeListener(_onIntent);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      Store.refreshRoles();
      Store.loadContacts();
    }
  }

  Future<void> _boot() async {
    if (!Store.settings.b('onboarded')) {
      final go = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF070B14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: const BorderSide(color: Color(0x1FFFFFFF))),
          title: Column(children: [const Logo(size: 84), const SizedBox(height: 8), Text(tr('onboardTitle'), textAlign: TextAlign.center)]),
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
    await Store.refreshRoles();
    final i = await Native.call<Map<dynamic, dynamic>>('initialIntent');
    if (i != null) {
      Store.intent.value = Map<String, String>.from(i);
    }
  }

  void _onIntent() {
    final m = Store.intent.value;
    if (m == null || !mounted) return;
    Store.intent.value = null;
    if (m['type'] == 'dial') {
      Store.dialNumber.value = m['value'] ?? '';
      final i = tabs.indexOf('dialer');
      if (i >= 0) {
        setState(() => tab = i);
      } else {
        openPage(context, 'dialer');
      }
    } else if (m['type'] == 'sms') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ThreadPage(address: m['value'] ?? '', draft: m['body'] ?? '')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = tabs;
    final idx = tab.clamp(0, t.length - 1);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(bottom: false, child: IndexedStack(index: idx, children: [for (final id in t) pageFor(id)])),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: SafeArea(
          top: false,
          child: Glass(
            blur: true, radius: 28, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(children: [
              for (var i = 0; i < t.length; i++)
                Expanded(
                  child: Tap(
                    radius: 22, onTap: () => setState(() => tab = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), color: idx == i ? const Color(0x263B82F6) : Colors.transparent),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Ai(kTabDefs[t[i]]![0], size: 23, color: idx == i ? kBlue : kMuted),
                        const SizedBox(height: 3),
                        Text(tr(kTabDefs[t[i]]![1]), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, color: idx == i ? kBlue : kMuted, fontWeight: FontWeight.w600)),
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
