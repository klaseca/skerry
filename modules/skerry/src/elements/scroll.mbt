///|
pub struct ScrollView {
  priv child : &@view.Content
  priv axis : @foundation.Axis
  priv offset : @reactive.Signal[Double]?
  priv style : @style.BoxStyle
  priv properties : @view.ViewProperties
  priv scrollbar : Bool
  priv scrollbar_style : @style.ScrollbarStyle?
  priv scrollbar_gutter : Bool
}

///|
pub fn scroll_view(child : &@view.Content) -> ScrollView {
  {
    child,
    axis: Vertical,
    offset: None,
    style: @style.BoxStyle(),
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
pub fn ScrollView::style(
  self : ScrollView,
  value : @style.BoxStyle,
) -> ScrollView {
  { ..self, style: self.style.merge(value), }
}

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
      self.child.build(),
      axis=self.axis,
      offset?=self.offset,
      style=self.style,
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
  disabled,
  debug,
  component,
  clip,
  translated,
}

///|
pub extend ScrollView with @view.Content::{build}
