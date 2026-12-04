import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../privacy_text.dart';
import '../ui.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context) {
    final ar = isAr;
    String t(Sec s) => ar ? s.ar : s.en;
    return Pg(
      title: t(kPrivacyTitle),
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        Glass(blur: true, child: Row(children: [
          const Logo(size: 54), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('app'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text(t(kPrivacyUpdated), style: const TextStyle(color: kMuted, fontSize: 12)),
          ])),
          const Ai('lock', size: 26, color: kBlue),
        ])),
        const SizedBox(height: 12),
        for (final sec in kPrivacy)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t(sec[0]), style: const TextStyle(color: kBlue, fontWeight: FontWeight.w800, fontSize: 15.5)),
              const SizedBox(height: 6),
              Text(t(sec[1]), style: const TextStyle(height: 1.55, fontSize: 13.5)),
            ])),
          ),
      ]),
    );
  }
}
