import 'map_utils.dart';

/// products/{id}
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.pricePaise,
    this.active = true,
    this.returnableBottle = false,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String unit;
  final int pricePaise;
  final bool active;
  final bool returnableBottle;
  final int sortOrder;

  factory Product.fromMap(String id, Map<String, dynamic> map) => Product(
        id: id,
        name: asString(map['name']),
        unit: asString(map['unit']),
        pricePaise: asInt(map['pricePaise']),
        active: asBool(map['active'], true),
        returnableBottle: asBool(map['returnableBottle']),
        sortOrder: asInt(map['sortOrder']),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'unit': unit,
        'pricePaise': pricePaise,
        'active': active,
        'returnableBottle': returnableBottle,
        'sortOrder': sortOrder,
      };
}
