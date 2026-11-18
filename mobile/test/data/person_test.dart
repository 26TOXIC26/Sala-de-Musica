import 'package:app/data/person.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('two people with the same id, name and picture are equal', () {
    expect(
      const Person(id: 'u1', name: 'Bob', avatarUrl: 'https://x.test/b.png'),
      const Person(id: 'u1', name: 'Bob', avatarUrl: 'https://x.test/b.png'),
    );
    expect(
      const Person(id: 'u1', name: 'Bob').hashCode,
      const Person(id: 'u1', name: 'Bob').hashCode,
    );
  });

  test('the hash follows the name too', () {
    expect(
      const Person(id: 'u1', name: 'Bob').hashCode,
      isNot(const Person(id: 'u1', name: 'Rob').hashCode),
    );
  });

  test('another id, name or picture is another person', () {
    const base = Person(id: 'u1', name: 'Bob');
    expect(base, isNot(const Person(id: 'u2', name: 'Bob')));
    expect(base, isNot(const Person(id: 'u1', name: 'Rob')));
    expect(
      base,
      isNot(const Person(id: 'u1', name: 'Bob', avatarUrl: 'https://x.test/b')),
    );
  });

  test('toString has the name only', () {
    expect(const Person(id: 'u1', name: 'Bob').toString(), 'Person(Bob)');
  });

  group('the Premium mark (bonus VI.3)', () {
    test('is off unless the backend says that the person is Premium', () {
      expect(const Person(id: 'u', name: 'A').premium, isFalse);
      expect(const Person(id: 'u', name: 'A', premium: true).premium, isTrue);
    });

    test('is part of what makes two people equal, and of the hash', () {
      const free = Person(id: 'u', name: 'A');
      const paid = Person(id: 'u', name: 'A', premium: true);

      expect(paid, const Person(id: 'u', name: 'A', premium: true));
      expect(paid, isNot(free));
      expect(paid.hashCode, isNot(free.hashCode));
    });
  });
}
