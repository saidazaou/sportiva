import 'json_utils.dart';

class Sport {
  const Sport({
    required this.id,
    required this.name,
    this.description = '',
    this.iconKey = 'soccer',
    this.colorHex = '#C6F432',
    this.sortOrder = 0,
    this.isActive = true,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String description;
  final String iconKey;
  final String colorHex;
  final int sortOrder;
  final bool isActive;
  final String? imageUrl;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'description': description,
    'icon_key': iconKey,
    'color_hex': colorHex,
    'sort_order': sortOrder,
    'is_active': isActive,
    'image_url': imageUrl,
  };

  factory Sport.fromMap(Map<String, Object?> m) => Sport(
    id: m['id'] as String,
    name: m['name'] as String? ?? '',
    description: m['description'] as String? ?? '',
    iconKey: m['icon_key'] as String? ?? 'soccer',
    colorHex: m['color_hex'] as String? ?? '#C6F432',
    sortOrder: toInt(m['sort_order']),
    isActive: toBool(m['is_active'], true),
    imageUrl: m['image_url'] as String?,
  );
}
