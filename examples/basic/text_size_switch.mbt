///|
/// A custom track and label share one focus target and one default action.
fn text_size_switch(large : @reactive.Signal[Bool]) -> @headless.Checkbox {
  let track = @elements.FlexStyle::computed(fn() {
    @elements.FlexStyle()
    .width(40.0)
    .height(22.0)
    .padding(@foundation.Insets::all(3.0))
    .justify_content(if large.get() { End } else { Start })
    .surface(
      @style.BoxStyle()
      .radius(11.0)
      .background(
        if large.get() {
          @style.accent_token
        } else {
          @style.border_token
        },
      ),
    )
  })
  let thumb = @elements.box().style(
    @style.BoxStyle()
    .width(16.0)
    .height(16.0)
    .radius(8.0)
    .background(@style.on_accent_token),
  )
  @headless.Checkbox::root()
  .checked(large)
  .accessible_name("Large text")
  .style(@elements.FlexStyle().spacing(10.0).align_items(Center).shrink(0.0))
  .children() <| [
    @headless.Checkbox::track().style(track).child(thumb),
    @elements.text("Large text"),
  ]
}
