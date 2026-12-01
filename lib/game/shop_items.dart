// Pure Dart (colors are stored as ARGB ints) so the catalog can be tested.

enum ShopKind { background, bottle }

class ShopItem {
  final String id;
  final ShopKind kind;
  final String name;
  final int price;

  /// Backgrounds only: three-stop gradients for the dark and light themes.
  final List<int> dark;
  final List<int> light;

  const ShopItem({
    required this.id,
    required this.kind,
    required this.name,
    required this.price,
    this.dark = const [],
    this.light = const [],
  });
}

const String kDefaultBackground = 'bg_purple';
const String kDefaultBottle = 'bt_classic';

const List<ShopItem> kShopItems = [
  // ---- backgrounds
  ShopItem(
    id: 'bg_purple',
    kind: ShopKind.background,
    name: 'Royal Purple',
    price: 0,
    dark: [0xFF1B1446, 0xFF3B1E6E, 0xFF5B2A86],
    light: [0xFFF3EEFF, 0xFFD9CCF5, 0xFFB9A5E8],
  ),
  ShopItem(
    id: 'bg_ocean',
    kind: ShopKind.background,
    name: 'Deep Ocean',
    price: 150,
    dark: [0xFF04202E, 0xFF0A4A6B, 0xFF1380A0],
    light: [0xFFE6F6FB, 0xFFB7E3F1, 0xFF7CC7E0],
  ),
  ShopItem(
    id: 'bg_sunset',
    kind: ShopKind.background,
    name: 'Sunset',
    price: 150,
    dark: [0xFF2B1038, 0xFF7A2A5A, 0xFFE0693F],
    light: [0xFFFFF1E6, 0xFFFFC9A8, 0xFFFF9A7A],
  ),
  ShopItem(
    id: 'bg_forest',
    kind: ShopKind.background,
    name: 'Forest',
    price: 200,
    dark: [0xFF0B2218, 0xFF14502F, 0xFF2A8048],
    light: [0xFFEAF7EC, 0xFFBFE5C7, 0xFF8CCB9B],
  ),
  ShopItem(
    id: 'bg_midnight',
    kind: ShopKind.background,
    name: 'Midnight',
    price: 250,
    dark: [0xFF05060F, 0xFF10132B, 0xFF1D2250],
    light: [0xFFEDEFF9, 0xFFCDD2EE, 0xFFA3ABDD],
  ),

  // ---- bottle styles
  ShopItem(
    id: 'bt_classic',
    kind: ShopKind.bottle,
    name: 'Classic Glass',
    price: 0,
  ),
  ShopItem(id: 'bt_neon', kind: ShopKind.bottle, name: 'Neon', price: 300),
  ShopItem(
    id: 'bt_gold',
    kind: ShopKind.bottle,
    name: 'Golden Rim',
    price: 400,
  ),
];

ShopItem? shopItemById(String id) {
  for (final i in kShopItems) {
    if (i.id == id) return i;
  }
  return null;
}

List<ShopItem> shopItemsOf(ShopKind kind) => [
  for (final i in kShopItems)
    if (i.kind == kind) i,
];
