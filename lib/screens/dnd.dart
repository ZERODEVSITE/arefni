import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../store.dart';
import '../ui.dart';

String fmtMin(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

bool dndNow() {
  final s = Store.settings;
  final now = DateTime.now();
  if (s.i('dndUntil') > now.millisecondsSinceEpoch) return true;
  if (!s.b('dnd')) return false;
  final nm = now.hour * 60 + now.minute;
  final st = s.i('dndStart'), en = s.i('dndEnd'), days = s.i('dndDays');
  final today = now.weekday % 7; // Sunday = 0
  final yest = (today + 6) % 7;
  bool d(int i) => ((days >> i) & 1) == 1;
  if (st == en) return d(today);
  if (st < en) return nm >= st && nm < en && d(today);
  return (nm >= st && d(today)) || (nm < en && d(yest));
}

class DndPage extends StatefulWidget {
  const DndPage({super.key});
  @override
  State<DndPage> createState() => _DndPageState();
}

class _DndPageState extends State<DndPage> {
  Future<void> _time(String key) async {
    final m = Store.settings.i(key);
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (t != null) await Store.settings.set(key, t.hour * 60 + t.minute);
  }

  Future<void> _quick(Duration d) async {
    await Store.settings.set('dndUntil', DateTime.now().add(d).millisecondsSinceEpoch);
    if (mounted) toast(context, tr('done'));
  }

  DateTime _tomorrow7() {
    final n = DateTime.now();
    var t = DateTime(n.year, n.month, n.day, 7);
    if (!t.isAfter(n)) t = t.add(const Duration(days: 1));
    return t;
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.settings;
    final until = s.i('dndUntil');
    final manual = until > DateTime.now().millisecondsSinceEpoch;
    final dayNames = isAr ? ['ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س'] : ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Pg(
        title: tr('dnd'),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Glass(
            blur: true,
            tint: dndNow() ? const Color(0x223B82F6) : null,
            child: Row(children: [
              Ai(dndNow() ? 'moonStars' : 'moon', size: 34, color: dndNow() ? kBlue : kMuted), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(dndNow() ? tr('dndActiveNow') : tr('dndInactive'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                if (manual) Text('${tr('dndUntilLbl')} ${fmtDate(until)}', style: const TextStyle(color: kMuted, fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 12),
          Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('dndQuick'), style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              GButton(icon: 'timer', label: tr('dnd1h'), onTap: () => _quick(const Duration(hours: 1))),
              GButton(icon: 'timer', label: tr('dnd2h'), onTap: () => _quick(const Duration(hours: 2))),
              GButton(icon: 'moon', label: tr('dndMorning'), onTap: () => _quick(_tomorrow7().difference(DateTime.now()))),
              if (manual) GButton(icon: 'close', label: tr('dndStop'), primary: true, onTap: () => s.set('dndUntil', 0)),
            ]),
          ])),
          const SizedBox(height: 12),
          Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SwitchRow(icon: 'calendar', title: tr('dndSchedule'), value: s.b('dnd'), onChanged: (v) => s.set('dnd', v)),
            Row(children: [
              Expanded(child: GButton(icon: 'clock', label: '${tr('dndFrom')}  ${fmtMin(s.i('dndStart'))}', onTap: () => _time('dndStart'))),
              const SizedBox(width: 8),
              Expanded(child: GButton(icon: 'clock', label: '${tr('dndTo')}  ${fmtMin(s.i('dndEnd'))}', onTap: () => _time('dndEnd'))),
            ]),
            const SizedBox(height: 12),
            Text(tr('dndDays'), style: const TextStyle(color: kMuted, fontSize: 12)),
            const SizedBox(height: 6),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                for (var i = 0; i < 7; i++)
                  Tap(radius: 20, onTap: () => s.set('dndDays', s.i('dndDays') ^ (1 << i)), child: Container(
                    width: 40, height: 40, alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: ((s.i('dndDays') >> i) & 1) == 1 ? const Color(0x553B82F6) : const Color(0x12FFFFFF), border: Border.all(color: ((s.i('dndDays') >> i) & 1) == 1 ? kBlue : const Color(0x1FFFFFFF))),
                    child: Text(dayNames[i], style: const TextStyle(fontWeight: FontWeight.w700)),
                  )),
              ]),
            ),
          ])),
          const SizedBox(height: 12),
          Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('dndWhat'), style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 8),
            Row(children: [
              for (final m in const ['reject', 'silence'])
                Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Tap(radius: 16, onTap: () => s.set('dndMode', m), child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12), alignment: Alignment.center,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: s.s('dndMode') == m ? const Color(0x333B82F6) : const Color(0x0FFFFFFF), border: Border.all(color: s.s('dndMode') == m ? kBlue : const Color(0x1FFFFFFF))),
                  child: Text(tr(m == 'reject' ? 'dndReject' : 'dndSilence'), style: TextStyle(fontWeight: FontWeight.w700, color: s.s('dndMode') == m ? kBlue : kText)),
                )))),
            ]),
            const SizedBox(height: 4),
            Text(tr('dndModeNote'), style: const TextStyle(color: kMuted, fontSize: 11.5)),
          ])),
          const SizedBox(height: 12),
          Glass(child: Column(children: [
            Align(alignment: AlignmentDirectional.centerStart, child: Text(tr('dndAllow'), style: const TextStyle(fontWeight: FontWeight.w700))),
            SwitchRow(icon: 'user', title: tr('dndContacts'), value: s.b('dndContacts'), onChanged: (v) => s.set('dndContacts', v)),
            SwitchRow(icon: 'star', title: tr('dndStarred'), value: s.b('dndStarred'), onChanged: (v) => s.set('dndStarred', v)),
            SwitchRow(icon: 'refresh', title: tr('dndRepeat'), sub: tr('dndRepeatSub'), value: s.b('dndRepeat'), onChanged: (v) => s.set('dndRepeat', v)),
            Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [const Ai('checkCircle', size: 16, color: kMuted), const SizedBox(width: 6), Expanded(child: Text(tr('dndAlways'), style: const TextStyle(color: kMuted, fontSize: 11.5)))])),
          ])),
        ]),
      ),
    );
  }
}
