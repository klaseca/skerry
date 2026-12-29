///|
test "overlay declarations and empty dynamic fragments do not introduce flex gaps" {
  let box = fn() {
    @typed.row().style(@typed.FlexStyle().width(20.0).height(10.0))
  }
  let declaration = fn() {
    @view.popup_surface(
      @view.OverlayAnchor(),
      visible=fn() { false },
      on_dismiss=fn() { () },
      fn() { @typed.column().build() },
    )
  }
  let tree = @fixture.row(style=@typed.FlexStyle().spacing(10.0), [
    box().build(),
    declaration(),
    @view.show(fn() { false }, box).build(),
    @view.show(fn() { true }, fn() {
      @fixture.for_each(fn() { [1, 2] }, k => k, fn(_) { declaration() })
    }).build(),
    box().build(),
    @view.show(fn() { true }, box).build(),
  ])
  let layout = tree.layout(
    size=Size(width=200.0, height=40.0),
    text_layout_system=test_text_layout_system(),
  )
  assert_eq(layout.children[4].x, 30.0)
  assert_eq(layout.children[5].x, 60.0)
}
