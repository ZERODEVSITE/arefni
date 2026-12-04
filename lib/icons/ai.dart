import 'package:flutter/material.dart';
import '../store.dart';
import 'app_icons.dart';

/// Icon widget: Ai('phone', size: 24, color: kBlue). Style (regular / bold / fill) follows the user's setting.
class Ai extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  final double weight; // kept for API compatibility
  const Ai(this.name, {super.key, this.size = 22, this.color, this.weight = 1.8});

  static IconData data(String name, [int? style]) {
    final l = kIconSet[name] ?? kIconSet['question']!;
    final s = style ?? Store.settings.i('iconStyle');
    return l[s.clamp(0, 2)];
  }

  @override
  Widget build(BuildContext context) => Icon(data(name), size: size, color: color ?? IconTheme.of(context).color);
}
