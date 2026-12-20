///|
/// Surface, command rows and separators, including nested menus.
#derive(Eq, Debug, Default)
pub struct MenuStyle {
  priv source : @style.StyleSource[MenuStyle]?
  surface : @style.BoxStyle
  item : @typed.ButtonStyle
  separator : @style.BoxStyle
}

///|
pub extend MenuStyle with Eq::{equal, not_equal}

///|
pub extend MenuStyle with Debug::{to_repr}

///|
pub fn MenuStyle::MenuStyle() -> MenuStyle {
  Default::default()
}

///|
pub fn MenuStyle::surface(
  self : MenuStyle,
  value : @style.BoxStyle,
) -> MenuStyle {
  { ..self, surface: self.surface.merge(value), }
}

///|
pub fn MenuStyle::item(
  self : MenuStyle,
  value : @typed.ButtonStyle,
) -> MenuStyle {
  { ..self, item: self.item.merge(value), }
}

///|
pub fn MenuStyle::separator(
  self : MenuStyle,
  value : @style.BoxStyle,
) -> MenuStyle {
  { ..self, separator: self.separator.merge(value), }
}

///|
pub impl @style.StyleSpec for MenuStyle with fn merge(self, other) {
  @style.merge_sources(self, other, fn(a, b) {
    {
      source: None,
      surface: a.surface.merge(b.surface),
      item: a.item.merge(b.item),
      separator: a.separator.merge(b.separator),
    }
  })
}

///|
pub impl @style.StyleSpec for MenuStyle with fn root_style(self) {
  @style.style_value(self.surface)
}

///|
pub impl @style.StyleSpec for MenuStyle with fn split_source(self) {
  ({ ..self, source: None, }, self.source)
}

///|
pub impl @style.StyleSpec for MenuStyle with fn freeze_fields(self, sheet) {
  {
    ..self,
    surface: @style.freeze_style(self.surface, sheet),
    item: @style.freeze_style(self.item, sheet),
    separator: @style.freeze_style(self.separator, sheet),
  }
}

///|
pub impl @style.StyleSpec for MenuStyle with fn has_source(self) {
  self.source is Some(_) ||
  @style.StyleSpec::has_source(self.surface) ||
  @style.StyleSpec::has_source(self.item) ||
  @style.StyleSpec::has_source(self.separator)
}

///|
pub impl @style.SourceStyle for MenuStyle with fn with_source(self, source) {
  { ..self, source, }
}

///|
pub extend MenuStyle with @style.StyleSpec::{merge, root_style, metrics, select}

///|
pub extend MenuStyle with @style.SourceStyle::{computed, bind}
