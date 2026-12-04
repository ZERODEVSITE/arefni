/// Dashboard tiles (user can reorder / hide them from Customize).
class TileDef {
  final String id, icon, title;
  const TileDef(this.id, this.icon, this.title);
}

const kTileDefs = <String, TileDef>{
  'dialer': TileDef('dialer', 'keypad', 'dialer'),
  'recents': TileDef('recents', 'history', 'recents'),
  'messages': TileDef('messages', 'sms', 'messages'),
  'contacts': TileDef('contacts', 'book', 'contacts'),
  'shield': TileDef('shield', 'shieldCheck', 'shield'),
  'emergency': TileDef('emergency', 'siren', 'emergency'),
  'recordings': TileDef('recordings', 'wave', 'recordings'),
  'stats': TileDef('stats', 'chart', 'stats'),
  'backup': TileDef('backup', 'upload', 'backup'),
  'perms': TileDef('perms', 'key', 'permCenter'),
  'customize': TileDef('customize', 'palette', 'customize'),
  'settings': TileDef('settings', 'sliders', 'settings'),
  'privacy': TileDef('privacy', 'lock', 'privacy'),
  'iconLib': TileDef('iconLib', 'sparkle', 'iconLib'),
};

/// Bottom-bar candidates.
const kTabDefs = <String, List<String>>{
  'home': ['layout', 'home'],
  'dialer': ['keypad', 'dialer'],
  'recents': ['history', 'recents'],
  'messages': ['sms', 'messages'],
  'shield': ['shieldCheck', 'shield'],
  'emergency': ['siren', 'emergency'],
  'contacts': ['book', 'contacts'],
};
