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
