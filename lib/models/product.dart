class Product {
  final int? id;
  final String name;
  final double price;
  final int quantity;
  final String? description;
  final String? imagePath;

  Product({
    this.id,
    required this.name,
    required this.price,
    required this.quantity,
    this.description,
    this.imagePath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
      'description': description,
      'imagePath': imagePath,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      name: map['name'],
      price: map['price'],
      quantity: map['quantity'],
      description: map['description'],
      imagePath: map['imagePath'],
    );
  }
}