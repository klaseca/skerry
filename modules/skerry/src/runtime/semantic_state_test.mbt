///|
test "snapshot reads applied choice state without running the getter" {
  let calls = Ref(0)
  let checked = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @typed.text("X")
      .build()
      .semantics(
        Checkbox,
        checked=@reactive.bind(fn() {
          calls.val += 1
          checked.get()
        }),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=100.0, height=40.0)))
  let before = calls.val
  for _ in 0..<2 {
    assert_eq(
      root.snapshot().unwrap().tree.nodes[0].semantics,
      Some(Checkbox(name="X", checked=false)),
    )
  }
  assert_eq(calls.val, before)
  checked.set(true)
  assert_eq(root.dirty(), Clean)
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Checkbox(name="X", checked=true)),
  )
  assert_eq(calls.val, before + 1)
}

///|
test "replaced semantics never subscribe and visual state remains reactive" {
  let reads = Ref(0)
  let old = @reactive.signal("First")
  let checked = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @controls.checkbox()
      .checked(checked)
      .build()
      .semantics(
        Radio,
        selected=@reactive.bind(fn() {
          reads.val += 1
          false
        }),
        accessible_name=@reactive.bind(fn() {
          reads.val += 1
          old.get()
        }),
      )
      .semantics(Button, accessible_name="Final")
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=100.0, height=40.0)
  ignore(root.record_scene(size~))
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Button(name="Final", can_activate=true)),
  )
  old.set("Changed")
  assert_eq(root.dirty(), Clean)
  assert_eq(reads.val, 0)
  checked.set(true)
  assert_eq(root.dirty(), NeedsPaint)
}
