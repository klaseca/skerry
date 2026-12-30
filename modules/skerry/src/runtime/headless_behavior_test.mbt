///|
test "both root factories accept no arguments and own local state per mount" {
  let box = @headless.Checkbox::root().child(@typed.text("Box"))
  let radio = @headless.Radio::root().child(@typed.text("Radio"))
  let root = @runtime.mount(
    fn() { @typed.column().children([box, radio, box, radio]) },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  for _ in 0..<2 {
    assert_true(root.key_down(test_key_event(KeyTab)))
    assert_true(root.key_down(test_key_event(KeySpace)))
    ignore(root.key_up(test_key_event(KeySpace)))
  }
  ignore(root.record_scene(size=Size(width=200.0, height=160.0)))
  let nodes = root.snapshot().unwrap().tree.nodes.filter(n => n.focusable)
  assert_eq(nodes.length(), 4)
  assert_true(nodes[0].semantics is Some(Checkbox(name="Box", checked=true)))
  assert_true(nodes[1].semantics is Some(Radio(name="Radio", selected=true)))
  assert_true(nodes[2].semantics is Some(Checkbox(name="Box", checked=false)))
  assert_true(nodes[3].semantics is Some(Radio(name="Radio", selected=false)))
}

///|
test "an injected checkbox behavior shares its state with both mounts" {
  let behavior = @behavior.CheckboxBehavior()
  let item = @headless.Checkbox::root(behavior~).child(@typed.text("Mail"))
  let root = @runtime.mount(
    fn() { @typed.column().children([item, item]) },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  assert_true(root.key_down(test_key_event(KeyTab)))
  assert_true(root.key_down(test_key_event(KeySpace)))
  ignore(root.key_up(test_key_event(KeySpace)))
  assert_true(behavior.checked.peek())
  ignore(root.record_scene(size=Size(width=200.0, height=160.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(
    nodes
    .filter(n => n.semantics is Some(Checkbox(name="Mail", checked=true)))
    .length(),
    2,
  )
}

///|
test "an injected radio behavior shares selection across mounts" {
  let behavior = @behavior.RadioBehavior()
  let changes = Ref(0)
  let item = @headless.Radio::root(behavior~)
    .on_change(_ => changes.val += 1)
    .child(@typed.text("Primary"))
  let app = @runtime.mount(
    fn() { @typed.column().children([item, item]) },
    text_layout_system=test_text_layout_system(),
  )
  defer app.dispose()
  for _ in 0..<2 {
    assert_true(app.key_down(test_key_event(KeyTab)))
    assert_true(app.key_down(test_key_event(KeySpace)))
    ignore(app.key_up(test_key_event(KeySpace)))
  }
  assert_true(behavior.selected.peek())
  assert_eq(changes.val, 1)
  ignore(app.record_scene(size=Size(width=200.0, height=160.0)))
  let nodes = app.snapshot().unwrap().tree.nodes
  assert_eq(
    nodes
    .filter(n => n.semantics is Some(Radio(name="Primary", selected=true)))
    .length(),
    2,
  )
}

///|
test "a cancelled radio change can be requested again" {
  let selected = @reactive.signal(false)
  let attempts = Ref(0)
  let item = @headless.Radio::root()
    .on_change(fn(event) {
      attempts.val += 1
      if attempts.val == 1 {
        event.prevent_default()
      }
    })
    .selected(selected)
    .child(@typed.text("Primary"))
  let app = @runtime.mount(
    fn() { item },
    text_layout_system=test_text_layout_system(),
  )
  defer app.dispose()
  assert_true(app.key_down(test_key_event(KeyTab)))
  for i in 0..<3 {
    assert_true(app.key_down(test_key_event(KeySpace)))
    ignore(app.key_up(test_key_event(KeySpace)))
    assert_eq(selected.peek(), i > 0)
  }
  assert_eq(attempts.val, 2)
}

///|
test "the last signal binding replaces the injected behavior for each choice" {
  let box = @behavior.CheckboxBehavior()
  let radio = @behavior.RadioBehavior()
  let previous = @reactive.signal(false)
  let checked = @reactive.signal(false)
  let selected = @reactive.signal(false)
  let app = @runtime.mount(
    fn() {
      @typed.column().children([
        @headless.Checkbox::root(behavior=box)
        .checked(previous)
        .checked(checked)
        .child(@typed.text("Mail")),
        @headless.Radio::root(behavior=radio)
        .selected(previous)
        .selected(selected)
        .child(@typed.text("Primary")),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer app.dispose()
  for _ in 0..<2 {
    assert_true(app.key_down(test_key_event(KeyTab)))
    assert_true(app.key_down(test_key_event(KeySpace)))
    ignore(app.key_up(test_key_event(KeySpace)))
  }
  assert_true(checked.peek())
  assert_true(selected.peek())
  assert_false(previous.peek())
  assert_false(box.checked.peek())
  assert_false(radio.selected.peek())
}

///|
test "choice handlers can apply the proposed value before the default action" {
  let box = @behavior.CheckboxBehavior()
  let radio = @behavior.RadioBehavior()
  let proposals : Array[Bool] = []
  let app = @runtime.mount(
    fn() {
      @typed.column().children([
        @headless.Checkbox::root(behavior=box)
        .on_change(fn(event) {
          proposals.push(event.value)
          box.checked.set(event.value)
        })
        .child(@typed.text("Mail")),
        @headless.Radio::root(behavior=radio)
        .on_change(fn(event) {
          proposals.push(event.value)
          radio.selected.set(event.value)
        })
        .child(@typed.text("Primary")),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer app.dispose()
  for _ in 0..<2 {
    assert_true(app.key_down(test_key_event(KeyTab)))
    for _ in 0..<2 {
      assert_true(app.key_down(test_key_event(KeySpace)))
      ignore(app.key_up(test_key_event(KeySpace)))
    }
  }
  assert_eq(proposals, [true, false, true])
  assert_false(box.checked.peek())
  assert_true(radio.selected.peek())
}
