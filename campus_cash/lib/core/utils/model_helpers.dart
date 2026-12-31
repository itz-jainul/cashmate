/// Utility mixin that provides value-equality based on a single identity field.
/// Usage: class MyModel with IdentityEquality<String> { @override String get id => myId; }
mixin IdentityEquality<T> {
  T get id;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other.runtimeType == runtimeType && (other as dynamic).id == id);

  @override
  int get hashCode => id.hashCode;
}
