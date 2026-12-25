///|
/// Display a String source. Constants create no effect; reactive sources
/// update an applied string per mount. Equal strings do not request layout.
pub fn text(
  value : &@value.StringValue,
  style? : TextStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  let content = @view.TextContent(value)
  @view.element(
    component_name="Text",
    style=style.unwrap_or(TextStyle()),
    layout=Text,
    measure=fn(context) {
      @view.text_measure(
        content.get(),
        context.font,
        context.text_layout_system,
      )
    },
    painter=text_painter(content),
    reactivity=@view.Reactivity().with_text(content),
    events=@view.ElementEvents(disabled?),
  )
}

///|
/// Format a Signal through Show. Custom formatting uses text(bind(() => ...)).
pub fn[T : Show] text_of(
  value : @reactive.Signal[T],
  style? : TextStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  text(@reactive.bind(fn() { value.get().to_string() }), style?, disabled?)
}

///|
fn text_painter(content : @view.TextContent) -> @view.Painter {
  let resolve = fn(
    foreground : @view.InheritedText,
    state,
    theme : @style.Theme,
    font : @foundation.FontSpec,
    layers : ReadOnlyArray[@style.StyleDeclaration],
  ) {
    let applied = @view.resolve_plain_style(
      layers,
      state,
      @diagnostics.ComputedStyle(
        font~,
        color=foreground.color.unwrap_or(theme.resolve(@style.text_token)),
        align=foreground.align.unwrap_or(TextStart),
      ),
      theme~,
    )
    @diagnostics.ComputedStyle(
      font~,
      color?=applied.color,
      align?=applied.align,
      radius?=if applied.outline_color is Some(_) {
        applied.radius
      } else {
        None
      },
      outline_color?=applied.outline_color,
      outline_width?=applied.outline_width,
      outline_offset?=applied.outline_offset,
    )
  }
  @view.Painter(fn(context, frame) {
    let palette = resolve(
      context.foreground,
      context.state,
      context.theme,
      context.font,
      context.styles,
    )
    context.draw_text_block(
      content.get(),
      frame.inset(context.padding),
      context.font,
      palette.color.unwrap(),
      palette.align.unwrap_or(TextStart),
    )
    context.stroke_appearance(frame, palette.radius.unwrap_or(0.0), palette)
  }).with_computed_style(fn(context) {
    resolve(
      context.foreground,
      context.state,
      context.theme,
      context.font,
      context.styles,
    )
  })
}
