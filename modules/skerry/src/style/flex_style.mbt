///|
/// Full row/column style. Item participation belongs to surface.flex; these
/// properties arrange the children of this particular flex container.
#derive(Eq, Debug, Default)
pub struct FlexStyle {
  priv source : StyleSource[FlexStyle]?
  surface : BoxStyle
  spacing : Double?
  fit_parent : Bool?
  justify_content : JustifyContent?
  align_items : AlignItems?
}

///|
pub fn FlexStyle::FlexStyle() -> FlexStyle {
  empty_flex_style
}

///|
let empty_flex_style : FlexStyle = Default::default()

///|
pub fn FlexStyle::surface(self : FlexStyle, value : BoxStyle) -> FlexStyle {
  { ..self, surface: self.surface.merge(value), }
}

///|
pub impl StyleSpec for FlexStyle with fn merge(self, other) {
  merge_sources(self, other, fn(self, other) {
    {
      source: None,
      surface: self.surface.merge(other.surface),
      spacing: merge_style_option(self.spacing, other.spacing),
      fit_parent: merge_style_option(self.fit_parent, other.fit_parent),
      justify_content: merge_style_option(
        self.justify_content,
        other.justify_content,
      ),
      align_items: merge_style_option(self.align_items, other.align_items),
    }
  })
}

///|
pub impl StyleSpec for FlexStyle with fn root_style(self) {
  self.surface
}

///|
pub impl StyleSpec for FlexStyle with fn metrics(self) {
  StyleMetrics(dimensions=[self.spacing], flags=[
    self.fit_parent.map(enabled => if enabled { 1 } else { 0 }),
    self.justify_content.map(value => {
      match value {
        Start => 0
        Center => 1
        End => 2
        SpaceBetween => 3
        SpaceAround => 4
        SpaceEvenly => 5
      }
    }),
    self.align_items.map(value => {
      match value {
        Start => 0
        Center => 1
        End => 2
        Stretch => 3
      }
    }),
  ])
}

///|
pub extend FlexStyle with StyleSpec::{merge, root_style, metrics, select}

///|
pub extend FlexStyle with Eq::{equal, not_equal}

///|
pub extend FlexStyle with Debug::{to_repr}

///|
pub fn FlexStyle::spacing(
  self : FlexStyle,
  value : &@value.DoubleValue,
) -> FlexStyle {
  apply_style_value(self, value.to_binding(), fn(self, value) {
    { ..self, spacing: Some(layout_length(value)), }
  })
}

///|
/// Limit both axes to the parent content size where the parent has a
/// definite size. Explicit max_width or max_height overrides that axis.
pub fn FlexStyle::fit_parent(
  self : FlexStyle,
  enabled~ : Bool = true,
) -> FlexStyle {
  { ..self, fit_parent: Some(enabled), }
}

///|
pub fn FlexStyle::justify_content(
  self : FlexStyle,
  value : JustifyContent,
) -> FlexStyle {
  { ..self, justify_content: Some(value), }
}

///|
pub fn FlexStyle::align_items(
  self : FlexStyle,
  value : AlignItems,
) -> FlexStyle {
  { ..self, align_items: Some(value), }
}

///|
pub fn FlexStyle::padding(
  self : FlexStyle,
  value : @foundation.Insets,
) -> FlexStyle {
  { ..self, surface: self.surface.padding(value), }
}

///|
pub fn FlexStyle::font(
  self : FlexStyle,
  value : @foundation.FontSpec,
) -> FlexStyle {
  { ..self, surface: self.surface.font(value), }
}

///|
pub fn FlexStyle::width(
  self : FlexStyle,
  value : &@value.DoubleValue,
) -> FlexStyle {
  self.surface(self.surface.width(value))
}

///|
pub fn FlexStyle::height(
  self : FlexStyle,
  value : &@value.DoubleValue,
) -> FlexStyle {
  self.surface(self.surface.height(value))
}

///|
pub fn FlexStyle::min_width(
  self : FlexStyle,
  value : &@value.DoubleValue,
) -> FlexStyle {
  self.surface(self.surface.min_width(value))
}

///|
pub fn FlexStyle::max_width(
  self : FlexStyle,
  value : &@value.DoubleValue,
) -> FlexStyle {
  self.surface(self.surface.max_width(value))
}

///|
pub fn FlexStyle::min_height(
  self : FlexStyle,
  value : &@value.DoubleValue,
) -> FlexStyle {
  self.surface(self.surface.min_height(value))
}

///|
pub fn FlexStyle::max_height(
  self : FlexStyle,
  value : &@value.DoubleValue,
) -> FlexStyle {
  self.surface(self.surface.max_height(value))
}

///|
pub fn FlexStyle::grow(
  self : FlexStyle,
  value : &@value.DoubleValue,
) -> FlexStyle {
  self.surface(self.surface.grow(value))
}

///|
pub fn FlexStyle::shrink(
  self : FlexStyle,
  value : &@value.DoubleValue,
) -> FlexStyle {
  self.surface(self.surface.shrink(value))
}

///|
pub fn FlexStyle::align_self(self : FlexStyle, value : AlignSelf) -> FlexStyle {
  { ..self, surface: self.surface.align_self(value), }
}

///|
pub fn FlexStyle::background(
  self : FlexStyle,
  value : &ColorValue,
) -> FlexStyle {
  { ..self, surface: self.surface.background(value), }
}

///|
pub fn FlexStyle::color(self : FlexStyle, value : &ColorValue) -> FlexStyle {
  { ..self, surface: self.surface.color(value), }
}

///|
pub fn FlexStyle::opacity(self : FlexStyle, value : Double) -> FlexStyle {
  { ..self, surface: self.surface.opacity(value), }
}

///|
pub fn FlexStyle::radius(self : FlexStyle, value : Double) -> FlexStyle {
  { ..self, surface: self.surface.radius(value), }
}

///|
pub fn FlexStyle::align(
  self : FlexStyle,
  value : @foundation.TextAlign,
) -> FlexStyle {
  { ..self, surface: self.surface.align(value), }
}

///|
pub fn FlexStyle::hovered(self : FlexStyle, value : Appearance) -> FlexStyle {
  { ..self, surface: self.surface.hovered(value), }
}

///|
pub fn FlexStyle::pressed(self : FlexStyle, value : Appearance) -> FlexStyle {
  { ..self, surface: self.surface.pressed(value), }
}

///|
pub fn FlexStyle::focused(self : FlexStyle, value : Appearance) -> FlexStyle {
  { ..self, surface: self.surface.focused(value), }
}

///|
pub fn FlexStyle::focus_visible(
  self : FlexStyle,
  value : Appearance,
) -> FlexStyle {
  { ..self, surface: self.surface.focus_visible(value), }
}

///|
pub fn FlexStyle::disabled(self : FlexStyle, value : Appearance) -> FlexStyle {
  { ..self, surface: self.surface.disabled(value), }
}

///|
pub fn FlexStyle::stroke(
  self : FlexStyle,
  color : &ColorValue,
  width~ : Double = 1.0,
) -> FlexStyle {
  { ..self, surface: self.surface.stroke(color, width~), }
}

///|
pub fn FlexStyle::outline(
  self : FlexStyle,
  color : &ColorValue,
  width~ : Double = 2.0,
  offset~ : Double = 2.0,
) -> FlexStyle {
  { ..self, surface: self.surface.outline(color, width~, offset~), }
}

///|
pub impl StyleSpec for FlexStyle with fn split_source(self) {
  ({ ..self, source: None, }, self.source)
}

///|
pub impl SourceStyle for FlexStyle with fn with_source(self, source) {
  { ..self, source, }
}

///|
pub extend FlexStyle with SourceStyle::{computed, bind}

///|
pub impl StyleSpec for FlexStyle with fn freeze_fields(self, sheet) {
  { ..self, surface: freeze_style(self.surface, sheet), }
}

///|
pub impl StyleSpec for FlexStyle with fn has_source(self) {
  self.source is Some(_) || StyleSpec::has_source(self.surface)
}

///|
pub fn FlexStyle::resolve(
  layers : ReadOnlyArray[StyleDeclaration],
) -> FlexStyle {
  let mut result = FlexStyle()
  let mut surface = BoxStyle()
  for layer in layers {
    let value : FlexStyle? = layer.get()
    if value is Some(value) {
      result = result.merge(value)
    }
    // A wrapping component can also supply common root geometry. Keep it in
    // the same order used by paint, inherited fonts and layout invalidation.
    surface = surface.merge(layer.layout)
  }
  { ..result, surface, }
}
