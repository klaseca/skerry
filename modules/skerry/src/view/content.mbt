///|
/// Build one view in the current component scope. Implement this on a
/// component description to let containers accept it alongside existing views.
pub(open) trait Content {
  fn build(Self) -> View
}

///|
/// Existing views keep their identity. A view can only be mounted once.
pub impl Content for View with fn build(self) {
  self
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
