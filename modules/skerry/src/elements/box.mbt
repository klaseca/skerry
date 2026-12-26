///|
struct Box {
  fill_height : Double?
  styles : @style.StyleLayers[@style.BoxStyle]
  properties : @view.ViewProperties
}

///|
pub fn box() -> Box {
  {
    fill_height: None,
    styles: @style.StyleLayers(),
    properties: Default::default(),
  }
}

///|
pub impl BoxStyled for Box with fn update_style(self, f) {
  { ..self, styles: f(self.styles), }
}

///|
pub extend Box with BoxStyled::{style, style_token}

///|
pub impl @view.Content for Box with fn build(self) {
  self.properties.apply(
    match self.fill_height {
      None => @raw.box(style=self.styles.as_style())
      Some(height) => @raw.fill_box(height, style=self.styles.as_style())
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
  accessible_name,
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
