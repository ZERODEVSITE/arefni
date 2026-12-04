import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../phone_info.dart';
import '../store.dart';
import '../ui.dart';

class NumberPage extends StatefulWidget {
  final String number;
  const NumberPage({super.key, required this.number});
  @override
  State<NumberPage> createState() => _NumberPageState();
}

class _NumberPageState extends State<NumberPage> {
  late final String n = norm(widget.number);
  bool blocked = false, spam = false, white = false;
  final noteCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final b = await Store.has('block', n), s = await Store.has('spam', n), w = await Store.has('white', n);
    final note = await Store.label('note', n);
    if (!mounted) return;
    setState(() { blocked = b; spam = s; white = w; noteCtl.text = note ?? ''; });
  }

  Future<void> toggle(String kind, bool on, [String label = '']) async {
    if (on) { await Store.put(kind, n, label); } else { await Store.del(kind, n); }
    await load();
  }

  Widget act(String icon, String label, VoidCallback onTap) => Expanded(
        child: Tap(onTap: onTap, child: Glass(padding: const EdgeInsets.symmetric(vertical: 14), child: Column(children: [
          Ai(icon, size: 24, color: kBlue), const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ]))),
      );

  @override
  Widget build(BuildContext context) {
    final name = Store.nameOf(n);
    final hidden = n.isEmpty;
    return Pg(
      title: name ?? (hidden ? tr('hiddenNum') : widget.number),
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
        Glass(blur: true, radius: 26, child: Column(children: [
          Container(
            width: 74, height: 74, alignment: Alignment.center,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [kBlue, kBlueDeep])),
            child: Ai(hidden ? 'eyeOff' : (name != null ? 'user' : 'phone'), size: 34, color: Colors.white),
          ),
          const SizedBox(height: 10),
          Directionality(textDirection: TextDirection.ltr, child: Text(hidden ? '' : widget.number, style: const TextStyle(fontSize: 22, fontVariations: [FontVariation('wght', 600)]))),
          const SizedBox(height: 10),
          Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
            ...infoChips(widget.number, spam: spam, force: true),
            if (name == null && !hidden) Pill(tr('unsaved'), icon: 'userPlus', color: kMuted),
            if (blocked) Pill(tr('blockedTab'), icon: 'ban', color: kRed),
            if (white) Pill(tr('whiteTab'), icon: 'checkCircle', color: const Color(0xFF22C55E)),
          ]),
        ])),
        const SizedBox(height: 12),
        if (!hidden) Row(children: [
          act('phone', tr('call'), () => Native.dial(widget.number)),
          const SizedBox(width: 8),
          act('chat', tr('whatsapp'), () => launchUrl(Uri.parse('https://wa.me/${intlDigits(n)}'), mode: LaunchMode.externalApplication)),
          const SizedBox(width: 8),
          act('sms', tr('sms'), () => launchUrl(Uri.parse('sms:${widget.number}'))),
          const SizedBox(width: 8),
          act('userPlus', tr('saveContact'), () async {
            final nm = await askText(context, tr('saveContact'), hint: tr('label'));
            if (nm != null && nm.isNotEmpty) await Native.call('addContact', {'name': nm, 'number': widget.number});
          }),
        ]),
        if (!hidden) Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4, left: 4, right: 4),
          child: Row(children: [
            const Ai('wifiOff', size: 15, color: kMuted), const SizedBox(width: 6),
            Expanded(child: Text(tr('waNote'), style: const TextStyle(color: kMuted, fontSize: 11.5))),
          ]),
        ),
        const SizedBox(height: 8),
        Glass(child: Column(children: [
          SwitchRow(icon: 'ban', title: tr('block'), value: blocked, onChanged: hidden ? (_) {} : (v) => toggle('block', v)),
          SwitchRow(icon: 'alert', title: tr('markSpam'), value: spam, onChanged: hidden ? (_) {} : (v) => toggle('spam', v)),
          SwitchRow(icon: 'checkCircle', title: tr('whitelist'), value: white, onChanged: hidden ? (_) {} : (v) => toggle('white', v)),
          if (!hidden && n.length >= 4) Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Align(alignment: AlignmentDirectional.centerStart, child: GButton(icon: 'filter', label: tr('blockPrefix'), onTap: () async {
              final p = await askText(context, tr('blockPrefix'), hint: tr('prefixHint'), initial: n.substring(0, 4), number: true);
              if (p != null && digits(p).isNotEmpty) { await Store.put('prefix', digits(p)); if (mounted) toast(context, tr('done')); }
            })),
          ),
        ])),
        const SizedBox(height: 12),
        if (!hidden) Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Ai('note', size: 20, color: kBlue), const SizedBox(width: 8), Text(tr('note'), style: const TextStyle(fontWeight: FontWeight.w700))]),
          const SizedBox(height: 8),
          TextField(
            controller: noteCtl, maxLines: 2,
            decoration: InputDecoration(hintText: tr('noteHint'), filled: true, fillColor: const Color(0x0FFFFFFF), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
          ),
          const SizedBox(height: 8),
          GButton(icon: 'check', label: tr('save'), primary: true, onTap: () async {
            final t = noteCtl.text.trim();
            if (t.isEmpty) { await Store.del('note', n); } else { await Store.put('note', n, t); }
            if (mounted) toast(context, tr('done'));
          }),
        ])),
      ]),
    );
  }
}
