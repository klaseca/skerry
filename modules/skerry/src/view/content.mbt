///|
/// A reusable description. Each build creates a fresh view in the current scope.
pub(open) trait Content {
  fn build(Self) -> View
}

///|
/// A container chooses how to store a batch. Both methods append in call order.
pub(open) trait Parent {
  fn children(Self, Array[&Content]) -> Self
  fn child(Self, &Content) -> Self = _
}

///|
impl Parent with fn child(self, item) {
  self.children([item])
}
