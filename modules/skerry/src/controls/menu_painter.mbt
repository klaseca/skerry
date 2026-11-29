///|
fn menu_item_painter(
  content : @view.TextContent,
  keyboard : () -> Bool,
  expanded? : () -> Bool,
) -> @view.Painter {
  let resolve = fn(
    state : @foundation.ControlState,
    theme : @style.Theme,
    font : @foundation.FontSpec,
    styles : ReadOnlyArray[@style.StyleDeclaration],
  ) {
    let is_expanded = match expanded {
      Some(read) => read()
      None => false
    }
    resolve_list_item_style(
      { ..state, focused: (state.focused && keyboard()) || is_expanded, },
      theme,
      font,
      styles,
      false,
    )
  }
  @view.Painter(fn(context, frame) {
    let palette = resolve(
      context.state,
      context.theme,
      context.font,
      context.styles,
    )
    context.fill_box(
      frame,
      palette.background.unwrap(),
      palette.radius.unwrap(),
    )
    context.stroke_appearance(frame, palette.radius.unwrap(), palette)
    let inner = frame.inset(context.padding)
    context.renderer.push_clip(inner)
    context.draw_text_block(
      content.get(),
      {
        ..inner,
        size: @foundation.Size(
          width=(inner.size.width - 24.0).max(0.0),
          height=inner.size.height,
        ),
      },
      context.font,
      palette.color.unwrap(),
      palette.align.unwrap(),
      center_vertical=true,
    )
    if expanded is Some(_) {
      let size = 10.0.min(inner.size.width).min(inner.size.height)
      let x = inner.origin.x + inner.size.width - size - 2.0
      let y = inner.origin.y + (inner.size.height - size) * 0.5
      let middle = @foundation.Point(x=x + size * 0.7, y=y + size * 0.5)
      context.renderer.draw_line(
        @foundation.Point(x=x + size * 0.3, y~),
        middle,
        palette.color.unwrap(),
        1.5,
      )
      context.renderer.draw_line(
        middle,
        @foundation.Point(x=x + size * 0.3, y=y + size),
        palette.color.unwrap(),
        1.5,
      )
    }
    context.renderer.pop_clip()
  }).with_computed_style(fn(context) {
    resolve(context.state, context.theme, context.font, context.styles)
  })
}
