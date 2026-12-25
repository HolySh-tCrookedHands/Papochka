class MenuItemModel {
  final int id;
  final String name;
  final String category;
  final double basePrice;

  MenuItemModel({
    required this.id,
    required this.name,
    required this.category,
    required this.basePrice,
  });

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    return MenuItemModel(
      id: json['id'],
      name: json['name'],
      category: json['category'],
      basePrice: double.parse(json['base_price'].toString()),
    );
  }
}

class ModifierModel {
  final int id;
  final String name;
  final String modType;
  final double extraPrice;

  ModifierModel({
    required this.id,
    required this.name,
    required this.modType,
    required this.extraPrice,
  });

  factory ModifierModel.fromJson(Map<String, dynamic> json) {
    return ModifierModel(
      id: json['id'],
      name: json['name'],
      modType: json['mod_type'],
      extraPrice: double.parse(json['extra_price'].toString()),
    );
  }
}

class CartItem {
  final MenuItemModel menuItem;
  final List<ModifierModel> modifiers;
  int quantity;

  CartItem({
    required this.menuItem,
    required this.modifiers,
    this.quantity = 1,
  });

  double get unitPrice =>
      menuItem.basePrice + modifiers.fold(0.0, (sum, m) => sum + m.extraPrice);

  double get totalPrice => unitPrice * quantity;
}
