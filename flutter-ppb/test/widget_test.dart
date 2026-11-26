
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ppb/models/product.dart';

void main() {
  test('Product berhasil membaca data JSON', () {
    final product = Product.fromJson({
      'id': 1,
      'name': 'Laptop Asus',
      'price': 12000000,
    });

    expect(product.id, 1);
    expect(product.name, 'Laptop Asus');
    expect(product.price, 12000000);
  });
}
