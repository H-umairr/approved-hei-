import 'package:flutter/material.dart';

import '../../mvvm/model/pta_status.dart';

export '../../mvvm/model/pta_status.dart' show BilloMood;

/// Billo, the cat detective (spec §7.1). Placeholder until the real art lands.
class Billo extends StatelessWidget {
  const Billo({super.key, this.mood = BilloMood.idle, this.size = 120, this.float = true});
  final BilloMood mood;
  final double size;
  final bool float;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Center(
      child: Text('🐱', style: TextStyle(fontSize: size * 0.6)),
    ),
  );
}
