import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../phone_info.dart';
import '../store.dart';
import '../ui.dart';
import 'number_page.dart';

/// personal | promo | bank | otp | spam  (works offline from sender and text patterns)
String classifyMessage(String address, String body, Set<String> spamKeys) {
  if (spamKeys.contains(Store.smsKey(address))) return 'spam';
  final alpha = RegExp(r'[A-Za-z]').hasMatch(address);
  final hasCode = RegExp(r'\b\d{4,8}\b').hasMatch(body);
  if (hasCode && RegExp(r'(otp|كود|رمز|verification|verify|code|التحقق)', caseSensitive: false).hasMatch(body)) return 'otp';
  if (RegExp(r'(رصيد|balance|بطاقة|card|debit|credit|تحويل|مشتريات|purchase|transaction|حسابك)', caseSensitive: false).hasMatch(body) &&
      (alpha || digits(address).length <= 6)) { return 'bank'; }
  final short = digits(address).isNotEmpty && digits(address).length <= 5;
  final kw = RegExp(r'(عرض|خصم|اشترك|ربحت|جائزة|مجاني|عروض|offer|promo|win|free|discount|sale|https?://|www\.)', caseSensitive: false).hasMatch(body);
  if (alpha || short || kw) return 'promo';
  return 'personal';
}

const _kindIcon = {'personal': 'user', 'promo': 'megaphone', 'bank': 'bank', 'otp': 'key', 'spam': 'alert'};

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});
  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  List<Map<String, dynamic>> threads = [];
  Set<String> spam = {};
  String f = 'all', q = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load(ask: true);
    Store.rev.addListener(_r);
  }

  void _r() => mounted ? load() : null;
  @override
  void dispose() {
    Store.rev.removeListener(_r);
    super.dispose();
  }

  Future<void> load({bool ask = false}) async {
    if (ask) await Native.perms(permNames['perm_sms']!);
    final t = await Native.list('smsThreads');
    final s = await Store.keys('spam');
    if (mounted) setState(() { threads = t; spam = s; loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final items = threads.where((t) {
      final a = t['address'] as String;
      final k = classifyMessage(a, t['snippet'] as String, spam);
      if (f != 'all' && k != f) return false;
      if (q.isEmpty) return true;
      final name = Store.nameOf(a) ?? '';
      return a.toLowerCase().contains(q) || name.toLowerCase().contains(q) || (t['snippet'] as String).toLowerCase().contains(q);
    }).toList();
    return Column(children: [
      Hdr(tr('messages'), actions: [
        Tap(radius: 16, onTap: () async {
          final n = await askText(context, tr('newMessage'), hint: tr('number'), number: true);
          if (n != null && n.isNotEmpty && context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => ThreadPage(address: n))).then((_) => load());
        }, child: const Padding(padding: EdgeInsets.all(8), child: Ai('edit', size: 24, color: kBlue))),
      ]),
      ValueListenableBuilder<Map<String, dynamic>>(
        valueListenable: Store.roles,
        builder: (_, r, __) => (r.isEmpty || r['sms'] == true) ? const SizedBox.shrink() : Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Glass(padding: const EdgeInsets.all(12), child: Row(children: [
            const Ai('sms', size: 22, color: kBlue), const SizedBox(width: 10),
            Expanded(child: Text(tr('bannerSms'), style: const TextStyle(fontSize: 12.5))),
            GButton(icon: 'check', label: tr('setDefault'), onTap: () => Native.call('requestRole', 'android.app.role.SMS')),
          ])),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
          decoration: InputDecoration(hintText: tr('search'), filled: true, fillColor: const Color(0x0FFFFFFF),
              prefixIcon: const Padding(padding: EdgeInsets.all(12), child: Ai('search', size: 20, color: kMuted)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
        ),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 42,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
          for (final k in const ['all', 'personal', 'promo', 'bank', 'otp', 'spam'])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Tap(radius: 20, onTap: () => setState(() => f = k), child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14), alignment: Alignment.center,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: f == k ? const Color(0x333B82F6) : const Color(0x0FFFFFFF), border: Border.all(color: f == k ? kBlue : const Color(0x1FFFFFFF))),
                child: Text(tr('m_$k'), style: TextStyle(color: f == k ? kBlue : kText, fontWeight: FontWeight.w600)),
              )),
            ),
        ]),
      ),
      Expanded(
        child: loading ? const Center(child: CircularProgressIndicator()) : items.isEmpty ? const Empty(icon: 'sms') : ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16), itemCount: items.length,
          itemBuilder: (_, i) {
            final t = items[i];
            final a = t['address'] as String;
            final kind = classifyMessage(a, t['snippet'] as String, spam);
            final name = Store.nameOf(a);
            final unread = t['unread'] as int;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tap(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ThreadPage(address: a))).then((_) => load()),
                child: Glass(padding: EdgeInsets.symmetric(horizontal: 12, vertical: Store.settings.b('compact') ? 8 : 12), child: Row(children: [
                  Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: kind == 'spam' ? const Color(0x33EF4444) : const Color(0x223B82F6)),
                    child: Center(child: name != null && name.isNotEmpty
                        ? Text(name.characters.first, style: const TextStyle(fontSize: 18, color: kBlue, fontWeight: FontWeight.w700))
                        : Ai(_kindIcon[kind]!, size: 22, color: kind == 'spam' ? kRed : kBlue)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(name ?? a, maxLines: 1, overflow: TextOverflow.ellipsis, textDirection: name == null ? TextDirection.ltr : null, style: TextStyle(fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w600, fontSize: 15.5))),
                      Text(fmtDate(t['date'] as int), style: const TextStyle(color: kMuted, fontSize: 10.5)),
                    ]),
                    const SizedBox(height: 2),
                    Text(t['snippet'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 12.5)),
                    if (kind != 'personal') Padding(padding: const EdgeInsets.only(top: 5), child: Pill(tr('m_$kind'), icon: _kindIcon[kind], color: kind == 'spam' ? kRed : kBlue)),
                  ])),
                  if (unread > 0) Container(margin: const EdgeInsetsDirectional.only(start: 8), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(12)), child: Text('$unread', style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700))),
                ])),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

class ThreadPage extends StatefulWidget {
  final String address;
  final String draft;
  const ThreadPage({super.key, required this.address, this.draft = ''});
  @override
  State<ThreadPage> createState() => _ThreadPageState();
}

class _ThreadPageState extends State<ThreadPage> {
  List<Map<String, dynamic>> msgs = [];
  final ctl = TextEditingController();
  final scroll = ScrollController();
  bool spam = false, sending = false;

  @override
  void initState() {
    super.initState();
    ctl.text = widget.draft;
    load();
  }

  Future<void> load() async {
    final m = await Native.list('smsThread', {'address': widget.address});
    final s = await Store.has('spam', Store.smsKey(widget.address));
    Native.call('markRead', {'address': widget.address});
    if (!mounted) return;
    setState(() { msgs = m; spam = s; });
    WidgetsBinding.instance.addPostFrameCallback((_) { if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent); });
  }

  Future<void> send() async {
    final t = ctl.text.trim();
    if (t.isEmpty || sending) return;
    setState(() => sending = true);
    await Native.perms(['android.permission.SEND_SMS']);
    final ok = await Native.call<bool>('sendSms', {'address': widget.address, 'body': t}) ?? false;
    if (!mounted) return;
    setState(() {
      sending = false;
      if (ok) { msgs = [...msgs, {'body': t, 'date': DateTime.now().millisecondsSinceEpoch, 'type': 2}]; ctl.clear(); }
    });
    if (!ok) toast(context, tr('failed'));
    Future.delayed(const Duration(milliseconds: 900), load);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.address;
    final name = Store.nameOf(a);
    final numeric = digits(a).isNotEmpty && !RegExp(r'[A-Za-z]').hasMatch(a);
    return Pg(
      title: name ?? a,
      actions: [
        if (numeric) Tap(radius: 16, onTap: () => Native.dial(a), child: const Padding(padding: EdgeInsets.all(8), child: Ai('phone', size: 22, color: kBlue))),
        Tap(radius: 16, onTap: () async {
          final k = Store.smsKey(a);
          if (spam) { await Store.del('spam', k); } else { await Store.put('spam', k); }
          load();
        }, child: Padding(padding: const EdgeInsets.all(8), child: Ai('alert', size: 22, color: spam ? kRed : kMuted))),
        if (numeric) Tap(radius: 16, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NumberPage(number: a))), child: const Padding(padding: EdgeInsets.all(8), child: Ai('info', size: 22))),
      ],
      child: Column(children: [
        Expanded(
          child: msgs.isEmpty ? const Empty(icon: 'sms') : ListView.builder(
            controller: scroll, padding: const EdgeInsets.fromLTRB(14, 6, 14, 10), itemCount: msgs.length,
            itemBuilder: (_, i) {
              final m = msgs[i];
              final mine = m['type'] == 2 || m['type'] == 4 || m['type'] == 5 || m['type'] == 6;
              return Align(
                alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: Container(
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    gradient: mine ? const LinearGradient(colors: [kBlue, kBlueDeep]) : null,
                    color: mine ? null : const Color(0x14FFFFFF),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: mine ? const Color(0x553B82F6) : const Color(0x1FFFFFFF)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SelectableText(m['body'] as String, style: const TextStyle(fontSize: 15)),
                    const SizedBox(height: 3),
                    Text(fmtDate(m['date'] as int), style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : kMuted)),
                  ]),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: ctl, minLines: 1, maxLines: 5,
                decoration: InputDecoration(hintText: tr('typeMessage'), filled: true, fillColor: const Color(0x14FFFFFF), border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
              ),
            ),
            const SizedBox(width: 8),
            Tap(
              radius: 26, onTap: send,
              child: Container(width: 50, height: 50, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [kBlue, kBlueDeep])),
                  child: Center(child: sending ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Ai('send', size: 22, color: Colors.white))),
            ),
          ]),
        ),
      ]),
    );
  }
}
