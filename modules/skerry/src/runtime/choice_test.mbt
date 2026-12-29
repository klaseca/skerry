///|
test "choice painting and semantics share the applied selection during a batch" {
  let model = @reactive.signal(false)
  let root = @runtime.mount(
    fn() { @controls.checkbox().checked(model).label("A") },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=40.0)
  let before = root.record_scene(size~)
  let during = @reactive.batch(fn() {
    model.set(true)
    let scene = root.record_scene(size~)
    model.set(false)
    scene
  })
  assert_eq(root.dirty(), Clean)
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Checkbox(name="A", checked=false)),
  )
  assert_eq(before.damage(during), None)
  model.set(true)
  assert_true(before.damage(root.record_scene(size~)) is Some(_))
}

///|
// test "styled radio group skips repaint when no indicator changes" {
//   let selected = @reactive.signal(3)
//   let root = @fixture.mount(
//     fn() { @legacy.radio_group(selected, [1, 2], label=n => n.to_string()) },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   ignore(root.record_scene(size=Size(width=140.0, height=80.0)))
//   selected.set(4)
//   assert_eq(root.dirty(), Clean)
//   selected.set(1)
//   assert_eq(root.dirty(), NeedsPaint)
// }

///|
test "decorative indicator and label share activation, cancellation and semantics" {
  let checked = @reactive.signal(false)
  let cancel = Ref(false)
  let changes = Ref(0)
  let clicks = Ref(0)
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root()
      .checked(checked)
      .children([
        @typed.box().style(@style.BoxStyle().width(24.0).height(24.0)),
        @typed.text("Accept"),
      ])
      .accessible_name("Accept")
      .on_change(fn(event) {
        changes.val += 1
        if cancel.val {
          event.prevent_default()
        }
      })
      .on_click(fn() { clicks.val += 1 })
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[0].semantics, Some(Checkbox(name="Accept", checked=false)))
  assert_false(nodes[1].focusable)
  assert_false(nodes[2].focusable)
  assert_true(root.click_at(size~, point=Point(x=5.0, y=5.0)))
  assert_true(checked.get())
  cancel.val = true
  assert_true(root.click_at(size~, point=Point(x=28.0, y=5.0)))
  assert_true(checked.get())
  assert_true(root.key_down(@foundation.KeyEvent(key=KeySpace, repeat=true)))
  assert_eq(changes.val, 2)
  assert_eq(clicks.val, 2)
  ignore(root.record_scene(size~))
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Checkbox(name="Accept", checked=true)),
  )
}

///|
test "reusing a choice builder creates independent local models" {
  let check = @controls.checkbox().label("Check")
  let radio = @controls.radio().label("Radio")
  let root = @runtime.mount(
    fn() { @typed.column().children([check, check, radio, radio]) },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=180.0, height=140.0)
  ignore(root.record_scene(size~))
  for key in [@foundation.KeyTab, KeySpace, KeyTab, KeyTab, KeySpace, KeySpace] {
    assert_true(root.key_down(test_key_event(key)))
    ignore(root.key_up(test_key_event(key)))
  }
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].semantics, Some(Checkbox(name="Check", checked=true)))
  assert_eq(nodes[2].semantics, Some(Checkbox(name="Check", checked=false)))
  assert_eq(nodes[3].semantics, Some(Radio(name="Radio", selected=true)))
  assert_eq(nodes[4].semantics, Some(Radio(name="Radio", selected=false)))
}

///|
// test "radio group snapshots options and observes external selection" {
//   let selected = @reactive.signal(1)
//   let items = [1, 2]
//   let group = @legacy.radio_group(selected, items, label=n => n.to_string())
//   items.clear()
//   let root = @fixture.mount(
//     fn() { group },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=180.0, height=140.0)
//   ignore(root.record_scene(size~))
//   selected.set(2)
//   assert_eq(root.dirty(), NeedsPaint)
//   ignore(root.record_scene(size~))
//   let nodes = root.snapshot().unwrap().tree.nodes
//   assert_eq(nodes[0].semantics, None)
//   assert_eq(nodes[1].semantics, Some(Radio(name="1", selected=false)))
//   assert_eq(nodes[2].semantics, Some(Radio(name="2", selected=true)))
// }
