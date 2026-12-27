///|
test "button base shares one activation boundary with its decorative child" {
  let count = Ref(0)
  let name = @reactive.signal("Add")
  let blocked = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @typed.column()
      .disabled(blocked)
      .children([
        @headless.Button::root()
        .child(@typed.text("+"))
        .accessible_name(name)
        .on_click(fn() { count.val += 1 }),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=60.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes.length(), 3)
  assert_eq(nodes[1].semantics, Some(Button(name="Add", can_activate=true)))
  assert_eq(nodes[2].semantics, None)
  assert_false(nodes[2].focusable)
  assert_true(root.key_down(test_key_event(KeyTab)))
  for key in [@foundation.KeyEnter, @foundation.KeySpace] {
    assert_true(root.key_down(test_key_event(key)))
    assert_true(root.key_down(@foundation.KeyEvent(key~, repeat=true)))
    ignore(root.key_up(test_key_event(key)))
  }
  assert_eq(count.val, 2)
  let point = @foundation.Point(x=2.0, y=2.0)
  assert_true(root.click_at(size~, point~))
  assert_eq(count.val, 3)
  ignore(root.record_scene(size~))
  name.set("Insert")
  assert_eq(root.dirty(), Clean)
  let node = root.snapshot().unwrap().tree.nodes[1]
  assert_eq(node.id, nodes[1].id)
  assert_true(node.state.focused)
  assert_eq(node.semantics, Some(Button(name="Insert", can_activate=true)))
  blocked.set(true)
  ignore(root.record_scene(size~))
  let disabled = root.snapshot().unwrap().tree.nodes[1]
  assert_true(disabled.disabled)
  assert_eq(disabled.semantics, Some(Button(name="Insert", can_activate=false)))
  ignore(root.click_at(size~, point~))
  assert_eq(count.val, 3)
}

///|
test "styled button shares its applied text with button semantics" {
  let title = @reactive.signal("Save")
  let root = @runtime.mount(
    fn() { @controls.button(title).on_click(fn() { () }) },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  for label in ["Save", "Save changes"] {
    title.set(label)
    ignore(root.record_scene(size=Size(width=180.0, height=50.0)))
    let nodes = root.snapshot().unwrap().tree.nodes
    assert_eq(nodes.length(), 2)
    assert_eq(nodes[0].components[0].name, "Button")
    assert_eq(nodes[1].semantics, None)
    assert_eq(nodes[0].semantics, Some(Button(name=label, can_activate=true)))
  }
}

///|
test "button tokens style only their parts and allow explicit names and local overrides" {
  let title = @reactive.signal("Save")
  let font = @foundation.FontSpec::default().size(22.0)
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        @controls.button(title)
        .accessible_name("Save document")
        .style(@typed.FlexStyle().radius(4.0)),
        @typed.row().child(@typed.text("Plain")),
      ])
    },
    theme=Theme(
      styles=@style.Styles()
        .set(
          @controls.button_token,
          @typed.FlexStyle().height(64.0).radius(9.0),
        )
        .set(@controls.button_label_token, @typed.TextStyle().font(font)),
    ),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let renderer = StyleRecorder()
  for value in ["Save", "Update"] {
    title.set(value)
    root.paint(renderer, size=Size(width=240.0, height=140.0))
    let nodes = root.snapshot().unwrap().tree.nodes
    assert_eq(nodes[1].frame.size.height, 64.0)
    assert_eq(nodes[1].computed_style.unwrap().radius, Some(4.0))
    assert_eq(
      nodes[1].semantics,
      Some(Button(name="Save document", can_activate=false)),
    )
    assert_eq(renderer.text[0].text, value)
    assert_eq(renderer.text[0].font, font)
    assert_eq(nodes[3].computed_style.unwrap().radius, None)
    assert_not_eq(renderer.text[1].font, font)
  }
}

///|
test "typed button keeps style layers and callbacks local to each builder" {
  let calls = Ref(0)
  let base = @controls.button("Save")
    .style(@style.FlexStyle().radius(12.0))
    .on_click(fn() { calls.val += 1 })
  let compact = base
    .disabled(false)
    .style(@style.FlexStyle().height(28.0))
    .on_click(fn() { calls.val += 10 })
  let root = @runtime.mount(
    fn() { @typed.column().children([base, compact]) },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=100.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_not_eq(nodes[1].id, nodes[3].id)
  assert_eq(nodes[3].computed_style.unwrap().radius, Some(12.0))
  assert_eq(nodes[3].frame.size.height, 28.0)
  for index in [1, 3] {
    let point = nodes[index].frame.origin
    assert_true(
      root.click_at(size~, point=Point(x=point.x + 4.0, y=point.y + 4.0)),
    )
  }
  assert_eq(calls.val, 11)
}
