class Person {
  const Person({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.premium = false,
  });

  final String id;

  final String name;

  final String? avatarUrl;

  final bool premium;

  @override
  bool operator ==(Object other) {
    return other is Person &&
        other.id == id &&
        other.name == name &&
        other.avatarUrl == avatarUrl &&
        other.premium == premium;
  }

  @override
  int get hashCode => Object.hash(id, name, avatarUrl, premium);

  @override
  String toString() => 'Person($name)';
}
