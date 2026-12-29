///|
struct ScrollView {
  child : &@view.Content
  axis : @foundation.Axis
  offset : @reactive.Signal[Double]?
  styles : @style.StyleLayers[@style.BoxStyle]
  properties : @view.ViewProperties
  scrollbar : Bool
  scrollbar_style : @style.ScrollbarStyle?
  scrollbar_gutter : Bool
}

///|
pub fn scroll_view(child : &@view.Content) -> ScrollView {
  {
    child,
    axis: Vertical,
    offset: None,
    styles: @style.StyleLayers(),
    properties: Default::default(),
    scrollbar: true,
    scrollbar_style: None,
    scrollbar_gutter: false,
  }
}

///|
pub fn ScrollView::axis(
  self : ScrollView,
  value : @foundation.Axis,
) -> ScrollView {
  { ..self, axis: value, }
}

///|
pub fn ScrollView::offset(
  self : ScrollView,
  value : @reactive.Signal[Double],
) -> ScrollView {
  { ..self, offset: Some(value), }
}

///|
pub impl BoxStyled for ScrollView with fn update_style(self, f) {
  { ..self, styles: f(self.styles), }
}

///|
pub extend ScrollView with BoxStyled::{style, style_token}

///|
pub fn ScrollView::scrollbar(self : ScrollView, value : Bool) -> ScrollView {
  { ..self, scrollbar: value, }
}

///|
pub fn ScrollView::scrollbar_style(
  self : ScrollView,
  value : @style.ScrollbarStyle,
) -> ScrollView {
  { ..self, scrollbar_style: Some(value), }
}

///|
pub fn ScrollView::scrollbar_gutter(
  self : ScrollView,
  value : Bool,
) -> ScrollView {
  { ..self, scrollbar_gutter: value, }
}

///|
pub impl @view.Content for ScrollView with fn build(self) {
  self.properties.apply(
    @raw.scroll_view(
      @view.Content::build(self.child),
      axis=self.axis,
      offset?=self.offset,
      style=self.styles.as_style(),
      scrollbar=self.scrollbar,
      scrollbar_style?=self.scrollbar_style,
      scrollbar_gutter=self.scrollbar_gutter,
    ),
  )
}

///|
pub impl @view.Element for ScrollView with fn properties(self) {
  self.properties
}

///|
pub impl @view.Element for ScrollView with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
pub extend ScrollView with @view.Element::{
  accessible_name,
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend ScrollView with @view.Content::{build}
