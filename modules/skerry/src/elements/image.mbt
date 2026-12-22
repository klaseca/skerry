///|
pub struct Image {
  priv value : &@value.ImageValue
  priv style : ImageStyle
  priv properties : @view.ViewProperties
}

///|
pub fn image(value : &@value.ImageValue) -> Image {
  { value, style: ImageStyle(), properties: Default::default(), }
}

///|
pub fn Image::style(self : Image, style : ImageStyle) -> Image {
  { ..self, style: self.style.merge(style), }
}

///|
pub impl @view.Content for Image with fn build(self) {
  self.properties.apply(@raw.image(self.value, style=self.style))
}

///|
pub impl @view.Element for Image with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for Image with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend Image with @view.Element::{
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Image with @view.Content::{build}
