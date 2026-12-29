///|
pub using @raw {box, fill_box, image, text, scroll_view}

///|
/// Format a Signal through Show. Custom formatting uses text(bind(() => ...)).
pub fn[T : Show] text_of(
  value : @reactive.Signal[T],
  style? : TextStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  text(@reactive.bind(fn() { value.get().to_string() }), style?, disabled?)
}
