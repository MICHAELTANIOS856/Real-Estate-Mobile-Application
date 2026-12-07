import 'package:flutter_test/flutter_test.dart';
import 'package:real_estate_app/services/demo_properties.dart';

void main() {
  test('eight varied fixtures cover rent sale and four governorates', () {
    expect(DemoProperties.fixtures, hasLength(8));
    expect(DemoProperties.fixtures.map((f) => f['mode']).toSet(), {
      'rent',
      'sale',
    });
    expect(DemoProperties.fixtures.map((f) => f['governorate']).toSet(), {
      'القاهرة',
      'الجيزة',
      'الإسكندرية',
      'الأقصر',
    });
    expect(
      DemoProperties.fixtures.map((f) => f['price']).toSet().length,
      greaterThan(5),
    );
  });
}
