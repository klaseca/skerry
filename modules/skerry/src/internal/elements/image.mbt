///|
/// Display a shared image. Equal-sized replacements repaint without layout.
pub fn image(
  value : &@value.ImageValue,
  style? : ImageStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  let content = @view.ImageContent(value)
  @view.element(
    component_name="Image",
    style=style.unwrap_or(ImageStyle()),
    measure=fn(context) { image_measure(content.get().size(), context.style) },
    painter=image_painter(content),
    reactivity=@view.Reactivity::image(content),
    events=@view.ElementEvents(disabled?),
  )
}

///|
fn image_measure(
  size : @foundation.Size,
  style : @style.BoxStyle,
) -> @view.Measure {
  let padding = style.layout.padding.unwrap_or(@foundation.Insets::all(0.0))
  let preferred_width = if style.layout.width is (None | Some(Auto)) {
    // A height constraint also changes the natural width while width is auto.
    let vertical_padding = padding.top + padding.bottom
    let height = match style.layout.height {
      Some(Px(h)) => h
      _ => size.height + vertical_padding
    }
    let height = match style.layout.max_height {
      Some(Px(maximum)) => height.min(maximum)
      _ => height
    }
    let height = match style.layout.min_height {
      Some(Px(minimum)) => height.max(minimum)
      _ => height
    }
    (height - vertical_padding).max(0.0) * size.width / size.height
  } else {
    size.width
  }
  fn(width, _) {
    let width = if width > 0.0 { width } else { preferred_width }
    let height = width * size.height / size.width
    {
      min_width: 0.0,
      max_width: preferred_width,
      min_height: height,
      max_height: height,
    }
  }
}

///|
fn image_painter(value : @view.ImageContent) -> @view.Painter {
  @view.Painter(fn(context, frame) {
    let palette = @view.resolve_box_style(
      context.state,
      context.theme,
      context.styles,
    )
    if palette.background is Some(color) {
      context.fill_box(frame, color, palette.radius.unwrap_or(0.0))
    }
    let style = @style.ImageStyle::resolve(context.styles)
    let image = value.get()
    if image.placement(
        frame.inset(context.padding),
        fit=style.fit.unwrap_or(Contain),
        alignment=style.alignment.unwrap_or(Center),
      )
      is Some(placement) {
      context.renderer.draw_image(image, placement)
    }
    context.stroke_appearance(frame, palette.radius.unwrap_or(0.0), palette)
  }).with_computed_style(fn(context) {
    @view.resolve_box_style(context.state, context.theme, context.styles)
  })
}
