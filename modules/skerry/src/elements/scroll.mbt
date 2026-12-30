///|
pub type ScrollView = Styled[ScrollContent, @style.BoxStyle]

///|
struct ScrollContent {
  child : &@view.Content
  axis : @foundation.Axis
  offset : @reactive.Signal[Double]?
  scrollbar : Bool
  scrollbar_style : @style.ScrollbarStyle?
  scrollbar_gutter : Bool
}

///|
pub fn scroll_view(child : &@view.Content) -> ScrollView {
  let content = ScrollContent::{
    child,
    axis: Vertical,
    offset: None,
    scrollbar: true,
    scrollbar_style: None,
    scrollbar_gutter: false,
  }
  styled(content, fn(scroll, style) {
    @raw.scroll_view(
      @view.Content::build(scroll.child),
      axis=scroll.axis,
      offset?=scroll.offset,
      style~,
      scrollbar=scroll.scrollbar,
      scrollbar_style?=scroll.scrollbar_style,
      scrollbar_gutter=scroll.scrollbar_gutter,
    )
  })
}

///|
pub fn ScrollView::axis(
  self : ScrollView,
  value : @foundation.Axis,
) -> ScrollView {
  { ..self, element: { ..self.element, axis: value, }, }
}

///|
pub fn ScrollView::offset(
  self : ScrollView,
  value : @reactive.Signal[Double],
) -> ScrollView {
  { ..self, element: { ..self.element, offset: Some(value), }, }
}

///|
pub fn ScrollView::scrollbar(self : ScrollView, value : Bool) -> ScrollView {
  { ..self, element: { ..self.element, scrollbar: value, }, }
}

///|
pub fn ScrollView::scrollbar_style(
  self : ScrollView,
  value : @style.ScrollbarStyle,
) -> ScrollView {
  { ..self, element: { ..self.element, scrollbar_style: Some(value), }, }
}

///|
pub fn ScrollView::scrollbar_gutter(
  self : ScrollView,
  value : Bool,
) -> ScrollView {
  { ..self, element: { ..self.element, scrollbar_gutter: value, }, }
}
