///|
priv struct ChoiceStyleParts {
  surface : @style.BoxStyle
  indicator : @style.BoxStyle
  label : @elements.TextStyle
  marker_color : @style.StyleColor?
  gap : Double?
}

///|
fn choice_painter(
  text : @view.TextContent,
  resolve : (
    @foundation.Rect,
    @foundation.ControlState,
    @style.Theme,
    @foundation.FontSpec,
    ReadOnlyArray[@style.StyleDeclaration],
  ) -> @diagnostics.ComputedStyle,
  draw_marker : (
    @view.PaintContext,
    @foundation.Rect,
    @diagnostics.ComputedStyle,
  ) -> Unit,
) -> @view.Painter {
  @view.Painter(fn(context, frame) {
    let frame = frame.inset(context.padding)
    let palette = resolve(
      frame,
      context.state,
      context.theme,
      context.font,
      context.styles,
    )
    let indicator = palette.indicator_size.unwrap()
    let gap = palette.indicator_gap.unwrap()
    let box_frame = @foundation.Rect(
      x=frame.origin.x,
      y=frame.origin.y + (frame.size.height - indicator.height) * 0.5,
      width=indicator.width,
      height=indicator.height,
    )
    context.fill_box(
      box_frame,
      palette.background.unwrap(),
      palette.radius.unwrap(),
    )
    context.stroke_appearance(box_frame, palette.radius.unwrap(), palette)
    if context.selected {
      draw_marker(context, box_frame, palette)
    }
    let label = text.get()
    if !label.is_empty() {
      context.draw_text_block(
        label,
        Rect(
          x=box_frame.origin.x + indicator.width + gap,
          y=frame.origin.y,
          width=(frame.size.width - indicator.width - gap).max(0.0),
          height=frame.size.height,
        ),
        context.font,
        palette.color.unwrap(),
        palette.align.unwrap(),
        center_vertical=true,
      )
    }
  }).with_computed_style(fn(context) {
    resolve(
      context.content,
      context.state,
      context.theme,
      context.font,
      context.styles,
    )
  })
}

///|
fn resolve_choice_style(
  frame : @foundation.Rect,
  state : @foundation.ControlState,
  theme : @style.Theme,
  font : @foundation.FontSpec,
  layers : ReadOnlyArray[@style.StyleDeclaration],
  radius~ : Double,
  parts : (@style.StyleDeclaration) -> ChoiceStyleParts?,
) -> @diagnostics.ComputedStyle {
  let base = @diagnostics.ComputedStyle(
    font~,
    radius~,
    align=TextStart,
    marker_color=theme.resolve(
      if state.disabled {
        @style.disabled_accent_token
      } else {
        @style.accent_token
      },
    ),
    indicator_size=Size(width=18.0, height=18.0),
    indicator_gap=8.0,
  )
  let mut result = apply_control_style(
    @view.apply_focus_ring(base, state, theme),
    choice_surface,
    @elements.TextStyle(),
    state,
    theme,
  )
  for layer in layers {
    guard parts(layer)
      is Some({ surface, indicator, label, marker_color, gap, }) else {
      result = apply_control_style(
        result,
        layer.layout,
        @elements.TextStyle(),
        state,
        theme,
      )
      continue
    }
    result = apply_control_style(
      result,
      surface.merge(indicator),
      label,
      state,
      theme,
    )
    let size = result.indicator_size.unwrap()
    let layout = @style.style_value(indicator).layout
    result = {
      ..result,
      marker_color: normal_part_color(
        result.marker_color,
        marker_color,
        state,
        theme,
      ),
      indicator_size: Some(
        Size(
          width=layout.width.map(style_length).unwrap_or(size.width),
          height=layout.height.map(style_length).unwrap_or(size.height),
        ),
      ),
      indicator_gap: merge_style_option(
        result.indicator_gap,
        gap.map(style_length),
      ),
    }
  }
  fit_choice_palette(result, frame)
}
