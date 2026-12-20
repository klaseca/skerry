///|
pub struct Box {
  priv fill_height : Double?
  priv style : @style.BoxStyle
  priv disabled : &@value.BoolValue?
}

///|
pub fn box() -> Box {
  { fill_height: None, style: @style.BoxStyle(), disabled: None, }
}

///|
pub fn Box::style(self : Box, style : @style.BoxStyle) -> Box {
  { ..self, style: self.style.merge(style), }
}

///|
pub fn Box::disabled(self : Box, value : &@value.BoolValue) -> Box {
  { ..self, disabled: Some(value), }
}

///|
pub impl @view.Content for Box with fn build(self) {
  match self.fill_height {
    None => @raw.box(style=self.style, disabled?=self.disabled)
    Some(height) =>
      @raw.fill_box(height, style=self.style, disabled?=self.disabled)
  }
}

///|
pub extend Box with @view.Content::{build}

///|
pub fn fill_box(height : Double) -> Box {
  { ..box(), fill_height: Some(height), }
}
