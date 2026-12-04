import 'package:flutter/material.dart';
import '../icons/ai.dart';
import '../l10n.dart';
import '../store.dart';
import '../tiles.dart';
import '../ui.dart';

class _SliderRow extends StatefulWidget {
  final String keyName, label, icon;
  final double min, max;
  final int divisions;
  const _SliderRow(this.keyName, this.label, this.icon, this.min, this.max, this.divisions);
  @override
  State<_SliderRow> createState() => _SliderRowState();
}

class _SliderRowState extends State<_SliderRow> {
  late double v = Store.settings.i(widget.keyName).toDouble();
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Ai(widget.icon, size: 18, color: kBlue), const SizedBox(width: 8), Expanded(child: Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w600))), Text('${v.round()}', style: const TextStyle(color: kMuted))]),
        Slider(value: v.clamp(widget.min, widget.max), min: widget.min, max: widget.max, divisions: widget.divisions, activeColor: kBlue,
            onChanged: (x) => setState(() => v = x), onChangeEnd: (x) => Store.settings.set(widget.keyName, x.round())),
      ]);
}

class CustomizePage extends StatelessWidget {
  const CustomizePage({super.key});

  List<String> _order() {
    final o = Store.settings.list('tilesOrder');
    return [...o.where(kTileDefs.containsKey), ...kTileDefs.keys.where((k) => !o.contains(k))];
  }

  Widget _card(String icon, String title, List<Widget> kids) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Ai(icon, size: 20, color: kBlue), const SizedBox(width: 8), Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))]),
          const SizedBox(height: 10), ...kids,
        ])),
      );

  @override
  Widget build(BuildContext context) {
    final s = Store.settings;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final order = _order();
        final hidden = s.list('tilesHidden');
        final tabs = s.list('tabs').where(kTabDefs.containsKey).toList();
        return Pg(
          title: tr('customize'),
          actions: [Tap(radius: 14, onTap: () => s.reset(['glass', 'blur', 'iconStyle', 'textScale', 'haptics', 'keyTone', 'showChips', 'compact', 'tabs', 'tilesOrder', 'tilesHidden']), child: Padding(padding: const EdgeInsets.all(6), child: Ai('refresh', size: 22, color: kMuted)))],
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
            _card('layout', tr('homeTiles'), [
              Text(tr('homeTilesSub'), style: const TextStyle(color: kMuted, fontSize: 12)),
              ReorderableListView(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), buildDefaultDragHandles: false,
                onReorder: (a, b) {
                  final l = [...order];
                  if (b > a) b -= 1;
                  l.insert(b, l.removeAt(a));
                  s.set('tilesOrder', l.join(','));
                },
                children: [
                  for (var i = 0; i < order.length; i++)
                    Container(
                      key: ValueKey(order[i]), padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(children: [
                        ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(8), child: Ai('reorder', size: 20, color: kMuted))),
                        Ai(kTileDefs[order[i]]!.icon, size: 22, color: hidden.contains(order[i]) ? kMuted : kBlue), const SizedBox(width: 10),
                        Expanded(child: Text(tr(kTileDefs[order[i]]!.title), style: TextStyle(fontWeight: FontWeight.w600, color: hidden.contains(order[i]) ? kMuted : kText))),
                        Switch(value: !hidden.contains(order[i]), onChanged: (v) {
                          final h = [...hidden];
                          if (v) { h.remove(order[i]); } else if (!h.contains(order[i])) { h.add(order[i]); }
                          s.set('tilesHidden', h.join(','));
                        }),
                      ]),
                    ),
                ],
              ),
            ]),
            _card('rows', tr('bottomBar'), [
              Text(tr('bottomBarSub'), style: const TextStyle(color: kMuted, fontSize: 12)), const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in kTabDefs.entries)
                  Tap(radius: 18, onTap: () {
                    final l = [...tabs];
                    if (l.contains(e.key)) {
                      if (l.length > 2) l.remove(e.key);
                    } else if (l.length < 5) {
                      l.add(e.key);
                    }
                    final ordered = kTabDefs.keys.where(l.contains).toList();
                    s.set('tabs', ordered.join(','));
                  }, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), color: tabs.contains(e.key) ? const Color(0x333B82F6) : const Color(0x0FFFFFFF), border: Border.all(color: tabs.contains(e.key) ? kBlue : const Color(0x1FFFFFFF))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [Ai(e.value[0], size: 18, color: tabs.contains(e.key) ? kBlue : kMuted), const SizedBox(width: 6), Text(tr(e.value[1]), style: TextStyle(fontWeight: FontWeight.w600, color: tabs.contains(e.key) ? kBlue : kText))]),
                  )),
              ]),
            ]),
            _card('palette', tr('lookFeel'), [
              _SliderRow('glass', tr('glassLevel'), 'sparkle', 0, 100, 20),
              _SliderRow('blur', tr('blurLevel'), 'eye', 0, 30, 15),
              _SliderRow('textScale', tr('textSize'), 'textT', 85, 130, 9),
              Text(tr('iconStyle'), style: const TextStyle(fontWeight: FontWeight.w600)), const SizedBox(height: 8),
              Row(children: [
                for (var i = 0; i < 3; i++)
                  Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Tap(radius: 16, onTap: () => s.set('iconStyle', i), child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: s.i('iconStyle') == i ? const Color(0x333B82F6) : const Color(0x0FFFFFFF), border: Border.all(color: s.i('iconStyle') == i ? kBlue : const Color(0x1FFFFFFF))),
                    child: Column(children: [Ai('shieldCheck', size: 26, color: s.i('iconStyle') == i ? kBlue : kText), const SizedBox(height: 4), Text(tr('iconStyle$i'), style: const TextStyle(fontSize: 11.5))]),
                  )))),
              ]),
              const SizedBox(height: 6),
              SwitchRow(icon: 'rows', title: tr('compactMode'), sub: tr('compactSub'), value: s.b('compact'), onChanged: (v) => s.set('compact', v)),
              SwitchRow(icon: 'tag', title: tr('showChips'), sub: tr('showChipsSub'), value: s.b('showChips'), onChanged: (v) => s.set('showChips', v)),
            ]),
            _card('smartphone', tr('feedback'), [
              SwitchRow(icon: 'wave', title: tr('haptics'), value: s.b('haptics'), onChanged: (v) => s.set('haptics', v)),
              SwitchRow(icon: 'keypad', title: tr('keyTone'), value: s.b('keyTone'), onChanged: (v) => s.set('keyTone', v)),
            ]),
          ]),
        );
      },
    );
  }
}
