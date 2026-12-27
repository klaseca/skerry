///|
/// Surface and label for menu items and select options.
#derive(Eq, Debug, Default)
pub struct ListItemStyle {
  priv source : @style.StyleSource[ListItemStyle]?
  surface : @style.BoxStyle
  label : @elements.TextStyle
}

///|
pub extend ListItemStyle with Eq::{equal, not_equal}

///|
pub extend ListItemStyle with Debug::{to_repr}

///|
pub fn ListItemStyle::ListItemStyle() -> ListItemStyle {
  Default::default()
}

///|
pub fn ListItemStyle::surface(
  self : ListItemStyle,
  value : @style.BoxStyle,
) -> ListItemStyle {
  { ..self, surface: self.surface.merge(value), }
}

///|
pub fn ListItemStyle::label(
  self : ListItemStyle,
  value : @elements.TextStyle,
) -> ListItemStyle {
  { ..self, label: self.label.merge(value), }
}

///|
pub impl @style.StyleSpec for ListItemStyle with fn merge(self, other) {
  @style.merge_sources(self, other, fn(self, other) {
    {
      source: None,
      surface: self.surface.merge(other.surface),
      label: self.label.merge(other.label),
    }
  })
}

///|
pub fn ListItemStyle::hovered(
  self : ListItemStyle,
  value : @style.Appearance,
) -> ListItemStyle {
  { ..self, surface: self.surface.hovered(value), }
}

///|
pub fn ListItemStyle::focused(
  self : ListItemStyle,
  value : @style.Appearance,
) -> ListItemStyle {
  { ..self, surface: self.surface.focused(value), }
}

///|
pub fn ListItemStyle::focus_visible(
  self : ListItemStyle,
  value : @style.Appearance,
) -> ListItemStyle {
  { ..self, surface: self.surface.focus_visible(value), }
}

///|
pub fn ListItemStyle::pressed(
  self : ListItemStyle,
  value : @style.Appearance,
) -> ListItemStyle {
  { ..self, surface: self.surface.pressed(value), }
}

///|
pub fn ListItemStyle::disabled(
  self : ListItemStyle,
  value : @style.Appearance,
) -> ListItemStyle {
  { ..self, surface: self.surface.disabled(value), }
}

///|
pub impl @style.StyleSpec for ListItemStyle with fn root_style(self) {
  text_root_style(self.surface, self.label)
}

///|
pub extend ListItemStyle with @style.StyleSpec::{
  merge,
  root_style,
  metrics,
  select,
}

///|
pub impl @style.StyleSpec for ListItemStyle with fn split_source(self) {
  ({ ..self, source: None, }, self.source)
}

///|
pub impl @style.SourceStyle for ListItemStyle with fn with_source(self, source) {
  { ..self, source, }
}

///|
pub extend ListItemStyle with @style.SourceStyle::{computed, bind}

///|
pub impl @style.StyleSpec for ListItemStyle with fn freeze_fields(self, sheet) {
  {
    ..self,
    surface: @style.freeze_style(self.surface, sheet),
    label: @style.freeze_style(self.label, sheet),
  }
}

///|
pub impl @style.StyleSpec for ListItemStyle with fn has_source(self) {
  self.source is Some(_) ||
  @style.StyleSpec::has_source(self.surface) ||
  @style.StyleSpec::has_source(self.label)
}
