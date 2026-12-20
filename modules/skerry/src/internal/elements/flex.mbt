///|
pub fn row(
  style? : FlexStyle,
  children : Array[@view.View],
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.container(
    children,
    component_name="Row",
    layout=Flex(Horizontal),
    style=style.unwrap_or(FlexStyle()),
    events=@view.ElementEvents(disabled?),
  )
}

///|
pub fn column(
  style? : FlexStyle,
  children : Array[@view.View],
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.container(
    children,
    component_name="Column",
    layout=Flex(Vertical),
    style=style.unwrap_or(FlexStyle()),
    events=@view.ElementEvents(disabled?),
  )
}

///|
pub fn stack(
  children : Array[@view.View],
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.container(
    children,
    component_name="Stack",
    layout=Stack,
    style=@style.BoxStyle(),
    events=@view.ElementEvents(disabled?),
  )
}

///|
pub fn fragment(
  children : Array[@view.View],
  disabled? : &@value.BoolValue,
) -> @view.View {
  @view.container(
    children,
    component_name="Fragment",
    layout=Stack,
    style=@style.BoxStyle(),
    events=@view.ElementEvents(disabled?),
  )
}
