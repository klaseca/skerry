///|
fn selection_leaf(painted : Ref[Bool]) -> @view.View {
  @view.element(
    style=@style.BoxStyle().width(30.0).height(30.0),
    painter=@view.Painter(fn(context, _) { painted.val = context.selected }).with_selection(),
  )
}

///|
test "standalone selection is sampled once per frame for painting and diagnostics" {
  let reads = Ref(0)
  let painted = Ref(false)
  let view = selection_leaf(painted).semantics(
    Checkbox,
    checked=@reactive.bind(fn() {
      reads.val += 1
      reads.val == 1
    }),
  )
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  for expected in [true, false] {
    state.paint(
      view,
      size=Size(width=100.0, height=40.0),
      text_color_recorder(),
      focused_path=None,
    )
    assert_eq(
      state.snapshot(view).unwrap().nodes[0].semantics,
      Some(Checkbox(name="", checked=expected)),
    )
    assert_eq(painted.val, expected)
  }
  assert_eq(reads.val, 2)
}

///|
test "a default checkbox keeps its visual state when diagnostics change roles" {
  let painted = Ref(true)
  let selected = @reactive.signal(true)
  let view = selection_leaf(painted)
    .semantics(Checkbox)
    .semantics(Radio, selected~)
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  let size = @foundation.Size(width=100.0, height=40.0)
  state.paint(view, size~, text_color_recorder(), focused_path=None)
  assert_eq(
    state.snapshot(view).unwrap().nodes[0].semantics,
    Some(Radio(name="", selected=true)),
  )
  assert_false(painted.val)
  let root = @fixture.mount(
    fn() { view },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  painted.val = true
  ignore(root.record_scene(size~))
  assert_false(painted.val)
  selected.set(false)
  assert_eq(root.dirty(), Clean)
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Radio(name="", selected=false)),
  )
}
