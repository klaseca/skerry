///|
pub struct Image {
  priv value : &@value.ImageValue
  priv style : ImageStyle
  priv disabled : &@value.BoolValue?
}

///|
pub fn image(value : &@value.ImageValue) -> Image {
  { value, style: ImageStyle(), disabled: None, }
}

///|
pub fn Image::style(self : Image, style : ImageStyle) -> Image {
  { ..self, style: self.style.merge(style), }
}

///|
pub fn Image::disabled(self : Image, value : &@value.BoolValue) -> Image {
  { ..self, disabled: Some(value), }
}

///|
pub impl @view.Content for Image with fn build(self) {
  @raw.image(self.value, style=self.style, disabled?=self.disabled)
}

///|
pub extend Image with @view.Content::{build}
