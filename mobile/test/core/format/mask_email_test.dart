import 'package:app/core/format/mask_email.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('maskEmail', () {
    test('keeps the first letter and the end from the @', () {
      expect(maskEmail('alice@42.fr'), 'a***@42.fr');
      expect(maskEmail('maya@studio.cc'), 'm***@studio.cc');
    });

    test('the length of the name does not show', () {
      expect(maskEmail('a@42.fr'), 'a***@42.fr');
      expect(maskEmail('a-very-long-name@42.fr'), 'a***@42.fr');
    });

    test('keeps the case of the first letter, and does not cut an emoji', () {
      expect(maskEmail('Alice@42.fr'), 'A***@42.fr');
      expect(maskEmail('😀smile@42.fr'), '😀***@42.fr');
    });

    test('spaces around the address do not count', () {
      expect(maskEmail('  alice@42.fr \n'), 'a***@42.fr');
    });

    test('the last @ is the one that counts', () {
      expect(maskEmail('a@b@42.fr'), 'a***@42.fr');
    });

    test('a text that is not an email keeps only its first letter', () {
      expect(maskEmail('alice'), 'a***');
      expect(maskEmail('@42.fr'), '@***');
    });

    test('an empty text stays empty', () {
      expect(maskEmail(''), '');
      expect(maskEmail('   '), '');
    });
  });
}
