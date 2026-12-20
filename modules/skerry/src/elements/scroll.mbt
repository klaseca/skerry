///|
pub struct ScrollView {
  priv child : &@view.Content
  priv axis : @foundation.Axis
  priv offset : @reactive.Signal[Double]?
  priv style : @style.BoxStyle
  priv disabled : &@value.BoolValue?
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
    disabled: None,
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
pub fn ScrollView::disabled(
  self : ScrollView,
  value : &@value.BoolValue,
) -> ScrollView {
  { ..self, disabled: Some(value), }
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
  @raw.scroll_view(
    self.child.build(),
    axis=self.axis,
    offset?=self.offset,
    style=self.style,
    disabled?=self.disabled,
    scrollbar=self.scrollbar,
    scrollbar_style?=self.scrollbar_style,
    scrollbar_gutter=self.scrollbar_gutter,
  )
}

///|
pub extend ScrollView with @view.Content::{build}
