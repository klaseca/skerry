///|
pub fn box(
  style? : @style.BoxStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.element(
    component_name="Box",
    style=style.unwrap_or(@style.BoxStyle()),
    layout=Intrinsic,
    measure=fn(context) {
      let size = context.style.layout
      fixed_size(
        match size.width {
          Some(Px(w)) => w
          _ => 0.0
        },
        match size.height {
          Some(Px(h)) => h
          _ => 0.0
        },
      )
    },
    painter=@view.box_painter(surface=true),
    events=@view.ElementEvents(disabled?),
  )
}

///|
pub fn fill_box(
  height : Double,
  style? : @style.BoxStyle,
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.element(
    component_name="FillBox",
    style=style.unwrap_or(@style.BoxStyle()),
    layout=FillWidth(height),
    measure=fn(_) { fixed_size(0.0, 0.0) },
    painter=@view.box_painter(surface=true),
    events=@view.ElementEvents(disabled?),
  )
}

///|
fn fixed_size(width : Double, height : Double) -> @view.Measure {
  fn(_, _) {
    {
      min_width: width,
      max_width: width,
      min_height: height,
      max_height: height,
    }
  }
}
