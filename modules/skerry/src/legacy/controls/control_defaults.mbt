///|
// Built-in interaction feedback forms the lowest paint layer. Concrete style
// declarations then retain their own normal/state/disabled precedence.
fn control_defaults(
  state : @foundation.ControlState,
  base : @diagnostics.ComputedStyle,
  theme : @style.Theme,
  shade_background~ : Bool = true,
) -> @diagnostics.ComputedStyle {
  let mut result = base
  if state.disabled {
    result = {
      ..result,
      background: result.background.map(@style.disabled_color),
      color: result.color.map(@style.disabled_color),
      stroke_color: result.stroke_color.map(@style.disabled_color),
      outline_color: result.outline_color.map(@style.disabled_color),
      marker_color: result.marker_color.map(@style.disabled_color),
      placeholder_color: result.placeholder_color.map(@style.disabled_color),
      caret_color: result.caret_color.map(@style.disabled_color),
      selection_color: result.selection_color.map(@style.disabled_color),
    }
  } else {
    if shade_background && (state.hovered || state.pressed) {
      // Compose both overlays before choosing their direction from the original
      // background. Hover must not reverse the pressed effect near the midpoint.
      let hover = if state.hovered { 0.04 } else { 0.0 }
      let press = if state.pressed { 0.12 } else { 0.0 }
      let amount = hover + (1.0 - hover) * press
      result = {
        ..result,
        background: result.background.map(color => color.contrast_shift(amount)),
      }
    }
    if state.hovered {
      result = {
        ..result,
        stroke_color: result.stroke_color.map(_ => {
          theme.resolve(@style.accent_token)
        }),
      }
    }
    result = @view.apply_focus_ring(result, state, theme)
  }
  result
}
