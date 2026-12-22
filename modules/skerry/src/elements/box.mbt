///|
pub struct Box {
  priv fill_height : Double?
  priv style : @style.BoxStyle
  priv properties : @view.ViewProperties
}

///|
pub fn box() -> Box {
  {
    fill_height: None,
    style: @style.BoxStyle(),
    properties: Default::default(),
  }
}

///|
pub fn Box::style(self : Box, style : @style.BoxStyle) -> Box {
  { ..self, style: self.style.merge(style), }
}

///|
pub impl @view.Content for Box with fn build(self) {
  self.properties.apply(
    match self.fill_height {
      None => @raw.box(style=self.style)
      Some(height) => @raw.fill_box(height, style=self.style)
    },
  )
}

///|
pub impl @view.Element for Box with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Box with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Box with @view.Element::{
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Box with @view.Content::{build}

///|
pub fn fill_box(height : Double) -> Box {
  { ..box(), fill_height: Some(height), }
}
