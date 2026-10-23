/// Somebody who is not the user: a friend, or a person who asked to be one. It is
/// the part of a friendship row that the pages of the Friends area need.
class Person {
  const Person({required this.id, required this.name, this.avatarUrl});

  /// The id of the user.
  final String id;

  final String name;

  /// The address of the picture, or `null` when the person has none.
  final String? avatarUrl;

  @override
  bool operator ==(Object other) {
    return other is Person &&
        other.id == id &&
        other.name == name &&
        other.avatarUrl == avatarUrl;
  }

  @override
  int get hashCode => Object.hash(id, name, avatarUrl);

  @override
  String toString() => 'Person($name)';
}
