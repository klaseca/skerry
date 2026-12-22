///|
test "standalone snapshot keeps the painted dynamic label" {
  let title = @reactive.signal("Save")
  let view = @controls.button(title).build()
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  state.paint(
    view,
    size=Size(width=100.0, height=40.0),
    text_color_recorder(),
    focused_path=None,
  )
  title.set("Send")
  assert_eq(
    state.snapshot(view).unwrap().nodes[0].semantics,
    Some(Button(name="Save", can_activate=false)),
  )
}

///|
test "standalone paint samples selection after detach" {
  let model = @reactive.signal(false)
  let view = @controls.checkbox().checked(model).label("A").build()
  let scope = @reactive.Scope::root()
  defer scope.dispose()
  let stop = scope.run(fn() {
    view.mount_reactivity(mark_layout_dirty=fn() { () }, mark_paint_dirty=fn() {
      ()
    })
  })
  stop()
  model.set(true)
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  state.paint(
    view,
    size=Size(width=100.0, height=40.0),
    text_color_recorder(),
    focused_path=None,
  )
  assert_eq(
    state.snapshot(view).unwrap().nodes[0].semantics,
    Some(Checkbox(name="A", checked=true)),
  )
}

///|
test "independent layout and paint preserve the previous frame's semantics" {
  let model = @reactive.signal(false)
  let view = @controls.checkbox().checked(model).label("A").build()
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  let size = @foundation.Size(width=100.0, height=40.0)
  state.paint(view, size~, text_color_recorder(), focused_path=None)
  model.set(true)
  ignore(view.layout(size~, text_layout_system=test_text_layout_system()))
  let other = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer other.dispose()
  other.paint(view, size~, text_color_recorder(), focused_path=None)
  assert_eq(
    other.snapshot(view).unwrap().nodes[0].semantics,
    Some(Checkbox(name="A", checked=true)),
  )
  assert_eq(
    state.snapshot(view).unwrap().nodes[0].semantics,
    Some(Checkbox(name="A", checked=false)),
  )
}
