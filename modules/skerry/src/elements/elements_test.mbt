///|
fn layout_system() -> @text.TextLayoutSystem {
  @text.TextLayoutSystem::from_metrics(
    TextMetricsProvider(measure=fn(_) {
      TextMetrics(width=10.0, line_height=20.0, baseline=16.0, caret_positions=[])
    }),
  )
}

///|
test "mixed content preserves order, identity and reactive state" {
  let disabled = @reactive.signal(false)
  let label = @reactive.signal("Before")
  let existing = @elements.text("Existing").build()
  let image = @foundation.Image(width=1, height=1, b"\x00\x00\x00\xff")
  let items : Array[&@view.Content] = [existing, @elements.image(image)]
  let base = @elements.row().child(@elements.text(label))
  let row = base.children(items).child(@elements.box())
  items.clear()
  let tree = @elements.column().disabled(disabled).children() <| [
    row, base,
  ]
  let system = layout_system()
  let root = @runtime.mount(fn() { tree.build() }, text_layout_system=system)
  defer root.dispose()
  let size = @foundation.Size(width=320.0, height=200.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes.iter().map(n => n.component_name).to_array(), [
    "Column", "Row", "Text", "Text", "Image", "Box", "Row", "Text",
  ])
  assert_eq(Some(nodes[3].id), existing.node_id_at_path([]))
  assert_not_eq(nodes[2].id, nodes[7].id)
  label.set("After")
  assert_eq(root.dirty(), NeedsLayout)
  disabled.set(true)
  ignore(root.record_scene(size~))
  let updated = root.snapshot().unwrap().tree.nodes
  assert_eq(updated[2].id, nodes[2].id)
  assert_true(updated[2].disabled)
}

///|
test "style merges declarations without changing a shared builder" {
  let base = @elements.box().style(@style.BoxStyle().width(30.0).height(10.0))
  let tree = @elements.row()
    .style(@elements.FlexStyle().align_items(Start))
    .children([base, base.style(@style.BoxStyle().height(20.0))])
  let system = layout_system()
  let root = @runtime.mount(fn() { tree.build() }, text_layout_system=system)
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=320.0, height=200.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].frame.size, Size(width=30.0, height=10.0))
  assert_eq(nodes[2].frame.size, Size(width=30.0, height=20.0))
}

///|
test "nested containers build only at the root and preserve scroll offset" {
  let offset = @reactive.signal(0.0)
  let item = @elements.fill_box(30.0)
  let body = @elements.column().children([item, item, item])
  let tree = @elements.scroll_view(body).offset(offset)
  let root = @runtime.mount(
    fn() { tree.build() },
    text_layout_system=layout_system(),
  )
  defer root.dispose()
  assert_true(
    root.scroll_at(
      size=Size(width=60.0, height=50.0),
      point=Point(x=5.0, y=5.0),
      delta=Point(x=0.0, y=100.0),
    ),
  )
  assert_eq(offset.get(), 40.0)
}

///|
test "stack and fragment compose with text_of" {
  let count = @reactive.signal(1)
  let group = @elements.fragment().child(@elements.text_of(count))
  let tree = @elements.stack().children([group, @elements.box()])
  let root = @runtime.mount(
    fn() { tree.build() },
    text_layout_system=layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=120.0, height=50.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes.iter().map(n => n.component_name).to_array(), [
    "Stack", "Fragment", "Text", "Box",
  ])
  count.set(2)
  assert_eq(root.dirty(), NeedsLayout)
}
