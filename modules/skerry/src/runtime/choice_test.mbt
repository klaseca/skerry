///|
test "a small choice cannot capture pointer input outside its bounds" {
  let checked = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @typed.column().child(
        @controls.checkbox()
        .checked(checked)
        .style(@style.FlexStyle().width(8.0).height(8.0)),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=80.0)
  assert_false(root.click_at(size~, point=Point(x=12.0, y=4.0)))
  assert_false(checked.peek())
  assert_true(root.click_at(size~, point=Point(x=4.0, y=4.0)))
  assert_true(checked.peek())
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[2].frame, nodes[1].content)
  assert_eq(nodes[3].frame, nodes[2].content)
}

///|
test "markers stay inside small indicators and grow back on resize" {
  let size = @foundation.Size(width=120.0, height=80.0)
  let side = @reactive.signal(6.0)
  let frame = @style.FlexStyle().width(side).height(side)
  let selected = @reactive.signal(true)
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        @controls.checkbox()
        .checked(selected)
        .slots(indicator=i => i.style(frame)),
        @controls.radio()
        .selected(selected)
        .slots(indicator=i => i.style(frame)),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  for length in [6.0, 0.0, 18.0] {
    side.set(length)
    ignore(root.record_scene(size~))
    let nodes = root.snapshot().unwrap().tree.nodes
    for i, normal in [10.0, 8.0] {
      let indicator = nodes[2 + i * 3].frame
      let marker = nodes[3 + i * 3].frame
      let expected = length.min(normal)
      assert_eq(indicator.size, Size(width=length, height=length))
      assert_eq(marker.size, Size(width=expected, height=expected))
      assert_eq(marker.origin.x, indicator.origin.x + (length - expected) * 0.5)
      assert_eq(marker.origin.y, indicator.origin.y + (length - expected) * 0.5)
    }
  }
}

///|
test "shared choice defaults isolate label replacements and slot overrides" {
  let replace = fn(_ : @typed.Text) { @typed.text("custom") }
  let base = @controls.checkbox().slots(label=replace)
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        base.label("old").label("new"),
        @controls.checkbox().label("new").slots(label=replace),
        @controls.checkbox().label("original"),
        @controls.radio().slots(label=replace).label(""),
        @controls.radio().label("original"),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=200.0, height=180.0)))
  let nodes = root.snapshot().unwrap().tree.nodes.filter(n => n.focusable)
  assert_eq(nodes.length(), 5)
  for index, name in ["custom", "custom", "original"] {
    assert_eq(nodes[index].semantics, Some(Checkbox(name~, checked=false)))
  }
  assert_eq(nodes[3].semantics, Some(Radio(name="custom", selected=false)))
  assert_eq(nodes[4].semantics, Some(Radio(name="original", selected=false)))
}

///|
test "choice label slots run in order per build and skip absent labels" {
  let calls : Array[String] = []
  let first = fn(t : @typed.Text) {
    calls.push("first")
    t
  }
  let second = fn(t : @typed.Text) {
    calls.push("second")
    t
  }
  let box = @controls.checkbox().slots(label=first)
  let radio = @controls.radio().slots(label=first)
  let named = box.label("old").slots(label=second).label("new")
  let option = radio.slots(label=second).label("option")
  assert_eq(calls, [])
  ignore(box.build())
  ignore(radio.build())
  assert_eq(calls, [])
  let root = @runtime.mount(
    fn() { @typed.column().children([named, option, named]) },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=200.0, height=150.0)))
  let nodes = root.snapshot().unwrap().tree.nodes.filter(n => n.focusable)
  assert_eq(nodes[0].semantics, Some(Checkbox(name="new", checked=false)))
  assert_eq(nodes[1].semantics, Some(Radio(name="option", selected=false)))
  assert_eq(calls, ["first", "second", "first", "second", "first", "second"])
}

///|
test "choice slots compose over theme tokens and preserve reactive names" {
  let name = @reactive.signal("Mail")
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        @controls.checkbox()
        .checked(@reactive.signal(true))
        .label(name)
        .slots(
          indicator=i => i.style(@style.FlexStyle().width(24.0)),
          marker=m => m.style(@style.FlexStyle().radius(1.0)),
          label=t => {
            t.style(@style.TextStyle().color(@foundation.Color::accent()))
          },
        )
        .slots(indicator=i => i.style(@style.FlexStyle().height(22.0))),
        @controls.radio()
        .selected(@reactive.signal(true))
        .label(name)
        .slots(label=t => {
          t.style(@style.TextStyle().color(@foundation.Color::accent()))
        }),
      ])
    },
    theme=Theme(
      styles=@style.Styles()
        .set(@controls.checkbox_indicator_token, @style.FlexStyle().width(20.0))
        .set(@controls.radio_marker_token, @style.FlexStyle().radius(3.0)),
    ),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=200.0, height=120.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[2].frame.size, Size(width=24.0, height=22.0))
  assert_eq(nodes[3].computed_style.unwrap().radius, Some(1.0))
  assert_eq(nodes[7].computed_style.unwrap().radius, Some(3.0))
  for i in [4, 8] {
    assert_eq(
      nodes[i].computed_style.unwrap().color,
      Some(@foundation.Color::accent()),
    )
  }
  name.set("Updated")
  ignore(root.record_scene(size~))
  let next = root.snapshot().unwrap().tree.nodes
  assert_eq(next[1].semantics, Some(Checkbox(name="Updated", checked=true)))
  assert_eq(next[5].semantics, Some(Radio(name="Updated", selected=true)))
}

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
  let nodes = root.snapshot().unwrap().tree.nodes.filter(n => n.focusable)
  assert_eq(nodes[0].semantics, Some(Checkbox(name="Check", checked=true)))
  assert_eq(nodes[1].semantics, Some(Checkbox(name="Check", checked=false)))
  assert_eq(nodes[2].semantics, Some(Radio(name="Radio", selected=true)))
  assert_eq(nodes[3].semantics, Some(Radio(name="Radio", selected=false)))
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

///|
test "a capped padded checkbox keeps the indicator and hit area inside its frame" {
  let checked = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @typed.column().child(
        @controls.checkbox()
        .checked(checked)
        .style(
          @style.FlexStyle()
          .width(60.0)
          .height(40.0)
          .max_height(10.0)
          .padding(@foundation.Insets::all(2.0)),
        ),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=80.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].frame.size.height, 10.0)
  assert_eq(nodes[2].frame.size.height, 6.0)
  assert_false(root.click_at(size~, point=Point(x=6.0, y=12.0)))
  assert_false(checked.peek())
}
