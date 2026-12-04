import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../phone_info.dart';
import '../ui.dart';

/// Full in-call screen (replaces the system / Samsung one when Arefni is the default phone app).
class InCallPage extends StatefulWidget {
  const InCallPage({super.key});
  @override
  State<InCallPage> createState() => _InCallPageState();
}

class _InCallPageState extends State<InCallPage> {
  static const ch = MethodChannel('site.zerodev.arefni/call');
  Map<String, dynamic> st = {'calls': []};
  Timer? timer;
  bool ending = false, loaded = false;

  @override
  void initState() {
    super.initState();
    ch.setMethodCallHandler((c) async {
      if (c.method == 'changed') refresh();
      return null;
    });
    refresh();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    try {
      final r = await ch.invokeMethod<Map<dynamic, dynamic>>('state');
      if (r == null || !mounted) return;
      final m = Map<String, dynamic>.from(r);
      final calls = (m['calls'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      m['calls'] = calls;
      if (calls.isEmpty) {
        if (loaded && !ending) {
          ending = true;
          setState(() => st = m);
          await Future.delayed(const Duration(milliseconds: 700));
          await ch.invokeMethod('finish');
        } else if (!loaded && !ending) {
          ending = true;
          await ch.invokeMethod('finish');
        }
        return;
      }
      loaded = true;
      setState(() => st = m);
    } catch (_) {}
  }

  Future<void> act(String m, [Map<String, dynamic>? a]) async {
    try { await ch.invokeMethod(m, a); } catch (_) {}
    refresh();
  }

  List<Map<String, dynamic>> get calls => (st['calls'] as List).cast<Map<String, dynamic>>();

  String clock(int connectMs) {
    if (connectMs <= 0) return '';
    final s = ((DateTime.now().millisecondsSinceEpoch - connectMs) / 1000).floor().clamp(0, 999999);
    final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
    String t(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${t(m)}:${t(sec)}' : '${t(m)}:${t(sec)}';
  }

  Widget ctl(String icon, String label, bool on, VoidCallback onTap) => Expanded(
        child: Tap(
          radius: 24, onTap: onTap,
          child: Container(
            margin: const EdgeInsets.all(5), padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: on ? const Color(0x553B82F6) : const Color(0x12FFFFFF),
              border: Border.all(color: on ? kBlue : const Color(0x1FFFFFFF)),
            ),
            child: Column(children: [Ai(icon, size: 26, color: on ? Colors.white : kText), const SizedBox(height: 6), Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))]),
          ),
        ),
      );

  Widget circle(String icon, Color c1, Color c2, VoidCallback onTap, {double size = 76}) => Tap(
        radius: size, onTap: onTap,
        child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [c1, c2]), boxShadow: [BoxShadow(color: c1.withOpacity(.4), blurRadius: 24)]), child: Center(child: Ai(icon, size: size * .42, color: Colors.white))),
      );

  void keypad(int id) {
    showModalBottomSheet(
      context: context, backgroundColor: const Color(0xFF070B14),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => Directionality(
        textDirection: TextDirection.ltr,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['*', '0', '#']])
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                for (final k in row) Tap(radius: 36, onTap: () { HapticFeedback.selectionClick(); act('dtmf', {'id': id, 'digit': k}); }, child: Container(width: 70, height: 62, alignment: Alignment.center, child: Text(k, style: const TextStyle(fontSize: 28)))),
              ]),
          ]),
        ),
      ),
    );
  }

  void quickReplies(int id) {
    final opts = [tr('qr1'), tr('qr2'), tr('qr3'), tr('qr4')];
    showModalBottomSheet(
      context: context, backgroundColor: const Color(0xFF070B14),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('declineWithMsg'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 10),
          for (final o in opts) Padding(padding: const EdgeInsets.only(bottom: 8), child: Tap(onTap: () { Navigator.pop(c); act('quickReply', {'id': id, 'text': o}); }, child: Glass(child: Row(children: [const Ai('sms', size: 20, color: kBlue), const SizedBox(width: 10), Expanded(child: Text(o))])))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = calls;
    if (cs.isEmpty) {
      return Scaffold(backgroundColor: Colors.transparent, body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Logo(size: 90), const SizedBox(height: 12), Text(tr('callEnded'), style: const TextStyle(color: kMuted))])));
    }
    final c = cs.firstWhere((e) => e['state'] == 'active' || e['state'] == 'ringing', orElse: () => cs.first);
    final id = c['id'] as int;
    final number = c['number'] as String;
    final name = c['name'] as String?;
    final state = c['state'] as String;
    final ringing = state == 'ringing';
    final route = st['route'] as int? ?? 1;
    final routes = st['routes'] as int? ?? 0;
    final muted = st['muted'] == true;
    final rec = st['recording'] == true;
    final info = describe(number);
    final others = cs.where((e) => e['id'] != id).toList();
    final status = ringing ? tr('incomingCall') : state == 'dialing' ? tr('calling') : state == 'holding' ? tr('onHold') : clock((c['connectMs'] as num).toInt());
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Logo(size: 22), const SizedBox(width: 6), Text(tr('app'), style: const TextStyle(color: kMuted, fontSize: 13))]),
            const SizedBox(height: 22),
            Container(
              width: 128, height: 128,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0x553B82F6), Color(0x221D4ED8)]), border: Border.all(color: c['spam'] == true ? kRed : const Color(0x663B82F6), width: 2), boxShadow: const [BoxShadow(color: Color(0x443B82F6), blurRadius: 40)]),
              child: Center(child: name != null && name.isNotEmpty ? Text(name.characters.first, style: const TextStyle(fontSize: 52, color: Colors.white, fontVariations: [FontVariation('wght', 700)])) : Ai(number.isEmpty ? 'eyeOff' : 'user', size: 56, color: Colors.white)),
            ),
            const SizedBox(height: 16),
            Text(name ?? (number.isEmpty ? tr('hiddenNum') : number), textAlign: TextAlign.center, textDirection: name == null ? TextDirection.ltr : null, style: const TextStyle(fontSize: 30, fontVariations: [FontVariation('wght', 700)])),
            if (name != null) Text(number, textDirection: TextDirection.ltr, style: const TextStyle(color: kMuted, fontSize: 16)),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
              ...infoChips(number, spam: c['spam'] == true, force: true),
              if (name == null && number.isNotEmpty && info.kind != 'service') Pill(tr('unsaved'), icon: 'userPlus', color: kMuted),
              if ((c['note'] as String).isNotEmpty) Pill(c['note'] as String, icon: 'note'),
            ]),
            const SizedBox(height: 14),
            Text(status, style: TextStyle(fontSize: ringing ? 18 : 22, color: ringing ? kBlue : kText, fontVariations: const [FontVariation('wght', 600)])),
            if (others.isNotEmpty) Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Tap(onTap: () => act('swap', {'id': others.first['id']}), child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
                const Ai('swap', size: 20, color: kBlue), const SizedBox(width: 10),
                Expanded(child: Text((others.first['name'] as String?) ?? (others.first['number'] as String), textDirection: TextDirection.ltr)),
                Text(tr('swapCalls'), style: const TextStyle(color: kBlue, fontSize: 12)),
              ]))),
            ),
            const Spacer(),
            if (ringing) ...[
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                Column(children: [circle('phoneOff', const Color(0xFFEF4444), const Color(0xFFB91C1C), () => act('reject', {'id': id})), const SizedBox(height: 6), Text(tr('decline'))]),
                Column(children: [circle('phone', kBlue, kBlueDeep, () => act('answer', {'id': id})), const SizedBox(height: 6), Text(tr('answer'))]),
              ]),
              const SizedBox(height: 18),
              GButton(icon: 'sms', label: tr('declineWithMsg'), onTap: () => quickReplies(id)),
            ] else ...[
              Row(children: [
                ctl(muted ? 'micOff' : 'mic', tr('mute'), muted, () => act('mute', {'on': !muted})),
                ctl('keypad', tr('keypadBtn'), false, () => keypad(id)),
                ctl('speaker', tr('speaker'), route == 8, () => act('route', {'mask': route == 8 ? 1 : 8})),
              ]),
              Row(children: [
                if ((routes & 2) != 0) ctl('bluetooth', tr('bluetooth'), route == 2, () => act('route', {'mask': route == 2 ? 1 : 2})),
                ctl('pause', tr('hold'), state == 'holding', () => act('hold', {'id': id, 'on': state != 'holding'})),
                ctl('record', tr('record'), rec, () => act('record', {'on': !rec})),
              ]),
              Row(children: [
                ctl('userPlus', tr('addCall'), false, () => act('addCall')),
                if (cs.length >= 2) ctl('merge', tr('mergeCalls'), false, () => act('merge')),
              ]),
              const SizedBox(height: 14),
              circle('phoneOff', const Color(0xFFEF4444), const Color(0xFFB91C1C), () => act('hangup', {'id': id}), size: 74),
            ],
          ]),
        ),
      ),
    );
  }
}
