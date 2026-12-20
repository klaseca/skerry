///|
#derive(Eq, Debug, Default)
pub struct CardStyle {
  surface : @elements.FlexStyle
  title : @elements.TextStyle
}

///|
pub fn CardStyle::CardStyle() -> CardStyle {
  Default::default()
}

///|
pub fn CardStyle::surface(
  self : CardStyle,
  value : @elements.FlexStyle,
) -> CardStyle {
  { ..self, surface: self.surface.merge(value), }
}

///|
pub fn CardStyle::title(
  self : CardStyle,
  value : @elements.TextStyle,
) -> CardStyle {
  { ..self, title: self.title.merge(value), }
}

///|
pub impl @style.StyleSpec for CardStyle with fn merge(self, other) {
  {
    surface: self.surface.merge(other.surface),
    title: self.title.merge(other.title),
  }
}

///|
pub extend CardStyle with @style.StyleSpec::{merge, root_style, metrics, select}

///|
pub extend CardStyle with Eq::{equal, not_equal}

///|
pub extend CardStyle with Debug::{to_repr}

///|
pub fn card(
  title : String,
  children : Array[&@view.Content],
  style~ : CardStyle = CardStyle(),
) -> @view.View {
  @elements.column()
  .style(style.select(s => s.surface))
  .child(@elements.text(title).style(style.select(s => s.title)))
  .children(children)
  .build()
  .component("Card")
}
