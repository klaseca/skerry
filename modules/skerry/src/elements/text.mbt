///|
pub struct Text {
  priv value : &@value.StringValue
  priv style : TextStyle
  priv properties : @view.ViewProperties
}

///|
pub fn text(value : &@value.StringValue) -> Text {
  { value, style: TextStyle(), properties: Default::default(), }
}

///|
pub fn Text::style(self : Text, style : TextStyle) -> Text {
  { ..self, style: self.style.merge(style), }
}

///|
pub impl @view.Content for Text with fn build(self) {
  self.properties.apply(@raw.text(self.value, style=self.style))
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
