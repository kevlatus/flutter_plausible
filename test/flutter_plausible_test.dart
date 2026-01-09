import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_plausible/flutter_plausible.dart';

void main() {
  test('Plausible instance creation', () {
    final plausible = Plausible(domain: 'example.com');
    expect(plausible.domain, 'example.com');
    expect(plausible.serverUrl, 'https://plausible.io');
  });
}
