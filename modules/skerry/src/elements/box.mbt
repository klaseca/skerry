///|
pub fn box(
  style? : @style.BoxStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.surface_leaf(style.unwrap_or(BoxStyle()), disabled?)
}

///|
pub fn fill_box(
  height : Double,
  style? : @style.BoxStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.surface_leaf(style.unwrap_or(BoxStyle()), fill_height=height, disabled?)
}
