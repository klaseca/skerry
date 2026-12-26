///|
struct Text {
  value : &@value.StringValue
  styles : @style.StyleLayers[TextStyle]
  properties : @view.ViewProperties
}

///|
pub fn text(value : &@value.StringValue) -> Text {
  { value, styles: @style.StyleLayers(), properties: Default::default(), }
}

///|
pub fn Text::style(self : Text, value : TextStyle) -> Text {
  { ..self, styles: self.styles.style(value), }
}

///|
pub fn Text::style_token(
  self : Text,
  token : @style.StyleToken[TextStyle],
) -> Text {
  { ..self, styles: self.styles.style_token(token), }
}

///|
pub impl @view.Content for Text with fn build(self) {
  self.properties.apply(@raw.text(self.value, style=self.styles.as_style()))
}

///|
pub impl @view.Element for Text with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Text with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Text with @view.Element::{
  accessible_name,
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Text with @view.Content::{build}

///|
/// Format a reactive value using Show.
pub fn[T : Show] text_of(value : @reactive.Signal[T]) -> Text {
  text(@reactive.bind(fn() { value.get().to_string() }))
}
