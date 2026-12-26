///|
struct Image {
  value : &@value.ImageValue
  styles : @style.StyleLayers[ImageStyle]
  properties : @view.ViewProperties
}

///|
pub fn image(value : &@value.ImageValue) -> Image {
  { value, styles: @style.StyleLayers(), properties: Default::default(), }
}

///|
pub fn Image::style(self : Image, value : ImageStyle) -> Image {
  { ..self, styles: self.styles.style(value), }
}

///|
pub fn Image::style_token(
  self : Image,
  token : @style.StyleToken[ImageStyle],
) -> Image {
  { ..self, styles: self.styles.style_token(token), }
}

///|
pub impl @view.Content for Image with fn build(self) {
  self.properties.apply(@raw.image(self.value, style=self.styles.as_style()))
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
  accessible_name,
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend Image with @view.Content::{build}
