///|
pub fn row(
  style? : FlexStyle,
  children : Array[@view.View],
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.flex_view(Horizontal, children, style.unwrap_or(FlexStyle()), disabled?)
}

///|
pub fn column(
  style? : FlexStyle,
  children : Array[@view.View],
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.flex_view(Vertical, children, style.unwrap_or(FlexStyle()), disabled?)
}

///|
pub fn stack(
  children : Array[@view.View],
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.stack_view(children, "Stack", disabled?)
}

///|
pub fn fragment(
  children : Array[@view.View],
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.stack_view(children, "Fragment", disabled?)
}
