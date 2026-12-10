/// Category model for task organization.
class CategoryModel {
  final String id;
  final String name;
  final String iconName;
  final String colorHex;
  final bool isDefault;

  const CategoryModel({
    required this.id,
    required this.name,
    this.iconName = 'folder',
    this.colorHex = '#2196F3',
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconName': iconName,
        'colorHex': colorHex,
        'isDefault': isDefault,
      };

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        iconName: json['iconName'] as String? ?? 'folder',
        colorHex: json['colorHex'] as String? ?? '#2196F3',
        isDefault: json['isDefault'] as bool? ?? false,
      );

  CategoryModel copyWith({
    String? id,
    String? name,
    String? iconName,
    String? colorHex,
    bool? isDefault,
  }) =>
      CategoryModel(
        id: id ?? this.id,
        name: name ?? this.name,
        iconName: iconName ?? this.iconName,
        colorHex: colorHex ?? this.colorHex,
        isDefault: isDefault ?? this.isDefault,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          iconName == other.iconName &&
          colorHex == other.colorHex &&
          isDefault == other.isDefault;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      iconName.hashCode ^
      colorHex.hashCode ^
      isDefault.hashCode;
}
