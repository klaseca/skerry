///|
/// Display a String source. Constants create no effect; reactive sources
/// update an applied string per mount. Equal strings do not request layout.
pub fn text(
  value : &@value.StringValue,
  style? : TextStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.text_leaf(
    @view.TextContent(value),
    @style.StyleDeclaration(style.unwrap_or(TextStyle())),
    disabled?,
  )
}

///|
/// Format a Signal through Show. Custom formatting uses text(bind(() => ...)).
pub fn[T : Show] text_of(
  value : @reactive.Signal[T],
  style? : TextStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  text(@reactive.bind(fn() { value.get().to_string() }), style?, disabled?)
}
