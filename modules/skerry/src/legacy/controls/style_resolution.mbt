///|
using @control_style {
  apply_control_style,
  control_defaults,
  merge_style_option,
  normal_part_color,
  resolve_text_part,
  text_root_style,
}

///|
fn min_double(left : Double, right : Double) -> Double {
  if left < right {
    left
  } else {
    right
  }
}

///|
fn max_double(left : Double, right : Double) -> Double {
  if left > right {
    left
  } else {
    right
  }
}

///|
fn clamp_double(value : Double, min : Double, max : Double) -> Double {
  if value < min {
    min
  } else if value > max {
    max
  } else {
    value
  }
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
