import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../surfaces/float_3d.dart';
import 'icon_3d_art.dart';

export 'icon_3d_art.dart' show Icon3DKind;

/// A shaded 3D-looking icon for tiles, onboarding and empty states.
/// Static by default (lists); pass [float] for a hero or a card's lead icon.
class Icon3D extends StatelessWidget {
  const Icon3D(this.kind, {super.key, this.size = 40, this.float = false, this.gyro = false, this.semanticLabel});

  final Icon3DKind kind;
  final double size;
  final bool float;
  final bool gyro;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    Widget art = SvgPicture.string(Icon3DArt.of(kind), width: size, height: size);
    if (float || gyro) {
      art = Float3D(size: size, phase: kind.index / Icon3DKind.values.length, float: float, gyro: gyro, child: art);
    }
    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      excludeSemantics: true,
      child: SizedBox.square(dimension: size, child: art),
    );
  }
}
