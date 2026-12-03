/// Shaded "clay" icons drawn in the style of `docs/brand/screens-concept.html`.
/// Midnight + lime brand pieces, warm gold for money, green for "approved".
enum Icon3DKind { coins, boxes, phone, shield, news, share }

abstract final class Icon3DArt {
  static const _defs = '''
<defs>
  <radialGradient id="gold" cx="35%" cy="30%" r="80%"><stop offset="0" stop-color="#FFF0A8"/><stop offset=".6" stop-color="#F7B500"/><stop offset="1" stop-color="#C98600"/></radialGradient>
  <linearGradient id="night" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#4A4A54"/><stop offset=".45" stop-color="#24242A"/><stop offset="1" stop-color="#0A0A0C"/></linearGradient>
  <linearGradient id="lime" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#F3FFC2"/><stop offset=".5" stop-color="#D4FF3A"/><stop offset="1" stop-color="#8DB012"/></linearGradient>
  <linearGradient id="grn" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#6EE7A0"/><stop offset="1" stop-color="#15803D"/></linearGradient>
  <linearGradient id="org" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFC27A"/><stop offset="1" stop-color="#E0681F"/></linearGradient>
  <linearGradient id="paper" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#D3D3DA"/></linearGradient>
  <radialGradient id="limeBall" cx="35%" cy="30%" r="80%"><stop offset="0" stop-color="#F5FFD0"/><stop offset=".55" stop-color="#D4FF3A"/><stop offset="1" stop-color="#86A80E"/></radialGradient>
  <radialGradient id="shadow" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#111114" stop-opacity=".28"/><stop offset="1" stop-color="#111114" stop-opacity="0"/></radialGradient>
</defs>
<ellipse cx="32" cy="59" rx="20" ry="3.6" fill="url(#shadow)"/>''';

  static String _svg(String body) => '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">$_defs$body</svg>';

  static const _coins = '''
<ellipse cx="32" cy="50" rx="20" ry="7" fill="#C98600"/><rect x="12" y="40" width="40" height="10" fill="#E3A200"/><ellipse cx="32" cy="40" rx="20" ry="7" fill="url(#gold)"/>
<ellipse cx="30" cy="34" rx="20" ry="7" fill="#C98600"/><rect x="10" y="24" width="40" height="10" fill="#E8A900"/><ellipse cx="30" cy="24" rx="20" ry="7" fill="url(#gold)"/>
<ellipse cx="24" cy="21.5" rx="9" ry="2.2" fill="#FFFFFF" opacity=".45"/>
<text x="30" y="28" text-anchor="middle" font-size="10" font-weight="800" fill="#9A6500" font-family="PlusJakartaSans">Rs</text>''';

  static const _boxes = '''
<rect x="8" y="30" width="26" height="24" rx="5" fill="url(#org)"/><rect x="8" y="30" width="26" height="6" rx="3" fill="#FFD9B0" opacity=".7"/>
<rect x="28" y="16" width="28" height="38" rx="6" fill="url(#night)"/><rect x="28" y="16" width="28" height="5" rx="2.5" fill="#fff" opacity=".12"/><rect x="33" y="24" width="18" height="3" rx="1.5" fill="#fff" opacity=".8"/><rect x="33" y="30" width="18" height="3" rx="1.5" fill="#fff" opacity=".5"/>
<g fill="#D4FF3A"><rect x="34" y="40" width="2" height="9"/><rect x="38" y="40" width="1" height="9"/><rect x="41" y="40" width="3" height="9"/><rect x="46" y="40" width="1" height="9"/><rect x="49" y="40" width="2" height="9"/></g>''';

  static const _phone = '''
<rect x="18" y="6" width="30" height="52" rx="8" fill="url(#night)"/><rect x="21" y="10" width="24" height="44" rx="5" fill="url(#lime)"/>
<path d="M21 30 L45 18 L45 30 Z" fill="#fff" opacity=".3"/><rect x="28" y="7.5" width="10" height="2.5" rx="1.2" fill="#3A3A42"/>
<circle cx="44" cy="46" r="9" fill="url(#gold)"/><text x="44" y="49.5" text-anchor="middle" font-size="9" font-weight="800" fill="#7A5200" font-family="PlusJakartaSans">Rs</text>''';

  static const _shield = '''
<path d="M32 6 L52 13 C52 34 46 48 32 58 C18 48 12 34 12 13 Z" fill="url(#grn)"/>
<path d="M32 6 L52 13 C52 22 51 30 48 37 L32 10 Z" fill="#fff" opacity=".18"/>
<path d="M23 32 l6 6 l12 -13" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>''';

  static const _news = '''
<rect x="10" y="12" width="40" height="44" rx="6" fill="url(#paper)"/><rect x="16" y="18" width="18" height="12" rx="3" fill="url(#night)"/><circle cx="29" cy="23" r="2.4" fill="#D4FF3A"/>
<rect x="37" y="19" width="8" height="3" rx="1.5" fill="#A2A2AA"/><rect x="37" y="25" width="8" height="3" rx="1.5" fill="#A2A2AA"/>
<rect x="16" y="35" width="29" height="3" rx="1.5" fill="#A2A2AA"/><rect x="16" y="41" width="29" height="3" rx="1.5" fill="#C4C4CB"/><rect x="16" y="47" width="20" height="3" rx="1.5" fill="#C4C4CB"/>
<circle cx="50" cy="14" r="7" fill="#EF4444"/><circle cx="48" cy="12" r="2.2" fill="#fff" opacity=".45"/>''';

  static const _share = '''
<path d="M14 22 h14 l4 5 h18 a5 5 0 0 1 5 5 v19 a5 5 0 0 1 -5 5 H14 a5 5 0 0 1 -5 -5 V27 a5 5 0 0 1 5 -5 Z" fill="url(#night)"/>
<path d="M9 30 h46 v3 H9 Z" fill="#fff" opacity=".12"/>
<circle cx="44" cy="20" r="12" fill="url(#limeBall)"/>
<path d="M39 21 l5 -5 l5 5 M44 16 v10" stroke="#111114" stroke-width="3" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="40" cy="15" r="3" fill="#fff" opacity=".5"/>''';

  static String of(Icon3DKind kind) => switch (kind) {
    Icon3DKind.coins => _svg(_coins),
    Icon3DKind.boxes => _svg(_boxes),
    Icon3DKind.phone => _svg(_phone),
    Icon3DKind.shield => _svg(_shield),
    Icon3DKind.news => _svg(_news),
    Icon3DKind.share => _svg(_share),
  };
}
