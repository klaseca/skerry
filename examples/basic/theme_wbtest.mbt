///|
test "text size switch moves its thumb without replacing the focus target" {
  let large = @reactive.signal(false)
  let app = @skerry.App(content=fn() { text_size_switch(large) })
  let system = @text.TextLayoutSystem::from_metrics(
    TextMetricsProvider(measure=fn(_) {
      TextMetrics(width=80.0, line_height=20.0, baseline=16.0, caret_positions=[])
    }),
  )
  let root = app.mount(text_layout_system=system)
  defer root.dispose()
  let size = @foundation.Size(width=200.0, height=40.0)
  ignore(root.record_scene(size~))
  let before = root.snapshot().unwrap().tree.nodes
  assert_true(root.key_down(KeyEvent(key=KeyTab)))
  assert_true(root.key_down(KeyEvent(key=KeySpace)))
  ignore(root.key_up(KeyEvent(key=KeySpace)))
  assert_true(large.get())
  ignore(root.record_scene(size~))
  let after = root.snapshot().unwrap().tree.nodes
  assert_eq(after[0].id, before[0].id)
  assert_true(after[0].state.focused)
  assert_true(after[2].frame.origin.x > before[2].frame.origin.x)
}

///|
test "Tab moves the outline between the switch track, checkbox and radio indicator" {
  let app = @skerry.App(content=app_view)
  let system = @text.TextLayoutSystem::from_metrics(
    TextMetricsProvider(measure=fn(_) {
      TextMetrics(width=40.0, line_height=20.0, baseline=16.0, caret_positions=[])
    }),
  )
  let root = app.mount(text_layout_system=system)
  defer root.dispose()
  let size = @foundation.Size(width=800.0, height=480.0)
  let id = fn(path) { root.view().node_id_at_path(path).unwrap() }
  let track = id([2, 0])
  let checkbox = id([3, 1])
  let circle = id([3, 2, 0])
  for _ in 0..<1 {
    assert_true(root.key_down(KeyEvent(key=KeyTab)))
  }
  for
    (target, outline) in [
      (id([2]), track),
      (checkbox, id([3, 1, 0])),
      (id([3, 2]), circle),
    ] {
    assert_true(root.key_down(KeyEvent(key=KeyTab)))
    ignore(root.record_scene(size~))
    let snapshot = root.snapshot().unwrap()
    assert_eq(snapshot.focused_node_id, Some(target))
    let rings = []
    for node in snapshot.tree.nodes {
      if node.computed_style is Some(style) && style.outline_color is Some(_) {
        rings.push(node.id)
      }
    }
    assert_eq(rings, [outline])
  }
}

///|
test "basic theme button cycles application modes without user theme state" {
  let app = @skerry.App(content=app_view)
  let system = @text.TextLayoutSystem::from_metrics(
    TextMetricsProvider(measure=fn(_) {
      TextMetrics(width=0.0, line_height=20.0, baseline=16.0, caret_positions=[])
    }),
  )
  let root = app.mount(text_layout_system=system)
  defer root.dispose()
  let theme_control = root.view().node_id_at_path([3, 3])
  assert_eq(root.theme(), Theme())
  assert_eq(app.theme_mode(), System)
  for _ in 0..<5 {
    assert_true(root.key_down(KeyEvent(key=KeyTab)))
  }
  assert_true(root.key_down(KeyEvent(key=KeySpace)))
  assert_true(root.key_up(KeyEvent(key=KeySpace)))
  assert_eq(app.theme_mode(), Light)
  assert_true(root.key_down(KeyEvent(key=KeySpace)))
  assert_true(root.key_up(KeyEvent(key=KeySpace)))
  assert_eq(app.theme_mode(), Dark)
  assert_eq(
    root.theme().tokens,
    @style.Theme(palette=@style.Palette::dark()).tokens,
  )
  assert_eq(root.view().node_id_at_path([3, 3]), theme_control)
  root.dispose()
  app.set_theme_mode(System)
  assert_eq(
    root.theme().tokens,
    @style.Theme(palette=@style.Palette::dark()).tokens,
  )
}
