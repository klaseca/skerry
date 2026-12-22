///|
using @control_style {
  apply_control_style,
  control_defaults,
  merge_style_option,
  normal_part_color,
  text_root_style,
}

///|
fn fit_choice_palette(
  palette : @diagnostics.ComputedStyle,
  frame : @foundation.Rect,
) -> @diagnostics.ComputedStyle {
  let size = palette.indicator_size.unwrap()
  {
    ..palette,
    indicator_size: Some(
      Size(
        width=size.width.min(frame.size.width.max(0.0)),
        height=size.height.min(frame.size.height.max(0.0)),
      ),
    ),
  }
}

///|
fn[S : @style.StyleSpec] choice_leaf(
  label : &@value.StringValue,
  style : S,
  component_name~ : String,
  painter~ : (@view.TextContent) -> @view.Painter,
  parts : (ReadOnlyArray[@style.StyleDeclaration]) -> (@style.BoxStyle, Double?),
) -> @view.View {
  let text = @view.TextContent(label)
  @view.element(
    component_name~,
    style~,
    measure=fn(context) {
      let (indicator, gap) = parts(context.styles)
      choice_measure_func(
        text.get(),
        context.font,
        choice_indicator_size(indicator),
        style_length(gap.unwrap_or(8.0)),
        context.text_layout_system,
      )
    },
    painter=painter(text).with_selection(),
    reactivity=@view.Reactivity().with_text(text),
  )
}

///|
fn choice_measure_func(
  label : String,
  font : @foundation.FontSpec,
  size : @foundation.Size,
  gap : Double,
  text_layout_system : @text.TextLayoutSystem,
) -> @view.Measure {
  if label.is_empty() {
    return fixed_measure(size)
  }
  let measure = @view.text_measure(label, font, text_layout_system)
  let decoration_width = size.width + gap
  fn(available_width, _available_height) {
    let label_width = if available_width > 0.0 {
      (available_width - decoration_width).max(0.0)
    } else {
      0.0
    }
    let label_size = measure(label_width, 0.0)
    let height = size.height.max(label_size.max_height)
    {
      min_width: decoration_width + label_size.min_width,
      max_width: decoration_width + label_size.max_width,
      min_height: height,
      max_height: height,
    }
  }
}

///|
fn choice_indicator_size(indicator : @style.BoxStyle) -> @foundation.Size {
  Size(
    width=style_length(indicator.layout.width.unwrap_or(18.0)),
    height=style_length(indicator.layout.height.unwrap_or(18.0)),
  )
}

///|
// Keep NaN, infinities and negative declarations out of intrinsic geometry.
fn style_length(value : Double) -> Double {
  if !value.is_nan() && !value.is_inf() {
    value.max(0.0)
  } else {
    0.0
  }
}

///|
fn fixed_measure(size : @foundation.Size) -> @view.Measure {
  fn(_, _) {
    {
      min_width: size.width,
      max_width: size.width,
      min_height: size.height,
      max_height: size.height,
    }
  }
}
