///|
pub struct Text {
  priv value : &@value.StringValue
  priv style : TextStyle
  priv disabled : &@value.BoolValue?
}

///|
pub fn text(value : &@value.StringValue) -> Text {
  { value, style: TextStyle(), disabled: None, }
}

///|
pub fn Text::style(self : Text, style : TextStyle) -> Text {
  { ..self, style: self.style.merge(style), }
}

///|
pub fn Text::disabled(self : Text, value : &@value.BoolValue) -> Text {
  { ..self, disabled: Some(value), }
}

///|
pub impl @view.Content for Text with fn build(self) {
  @raw.text(self.value, style=self.style, disabled?=self.disabled)
}

///|
pub extend Text with @view.Content::{build}

///|
/// Format a reactive value using Show.
pub fn[T : Show] text_of(value : @reactive.Signal[T]) -> Text {
  text(@reactive.bind(fn() { value.get().to_string() }))
}
