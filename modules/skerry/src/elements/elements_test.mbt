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
  let existing = @elements.text("Existing")
  let image = @foundation.Image(width=1, height=1, b"\x00\x00\x00\xff")
  let items : Array[&@view.Content] = [existing, @elements.image(image)]
  let base = @elements.row().child(@elements.text(label))
  let row = base.children(items).child(@elements.box())
  items.clear()
  let tree = @elements.column().disabled(disabled).children() <| [
    row, base,
  ]
  let system = layout_system()
  let root = @runtime.mount(fn() { tree }, text_layout_system=system)
  defer root.dispose()
  let size = @foundation.Size(width=320.0, height=200.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes.iter().map(n => n.component_name).to_array(), [
    "Column", "Row", "Text", "Text", "Image", "Box", "Row", "Text",
  ])
  assert_not_eq(Some(nodes[3].id), existing.build().node_id_at_path([]))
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
fn[E, S] themed(
  element : @elements.Styled[E, S],
  token : @style.StyleToken[S],
) -> @elements.Styled[E, S] {
  element.style_token(token)
}

///|
test "a shared style helper preserves parent capability and local overrides" {
  let row_token : @style.StyleToken[@style.FlexStyle] = @style.StyleToken("Row")
  let box_token : @style.StyleToken[@style.BoxStyle] = @style.StyleToken("Box")
  let item : @elements.Box = themed(@elements.box(), box_token).style(
    @style.BoxStyle().width(24.0),
  )
  let row : @elements.Flex = themed(@elements.row(), row_token).child(item)
  let app = @runtime.mount(
    fn() { @elements.column().child(row) },
    text_layout_system=layout_system(),
    theme=Theme(
      styles=@style.Styles()
        .set(row_token, @style.FlexStyle().height(40.0).align_items(Start))
        .set(box_token, @style.BoxStyle().width(12.0).height(16.0)),
    ),
  )
  defer app.dispose()
  ignore(app.record_scene(size=Size(width=100.0, height=80.0)))
  let nodes = app.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].frame.size.height, 40.0)
  assert_eq(nodes[2].frame.size, Size(width=24.0, height=16.0))
}

///|
test "a custom styled element applies properties and builds once per mount" {
  let builds = Ref(0)
  let item = @elements.styled("Mail", fn(value, style : @style.TextStyle) {
      builds.val += 1
      @elements.text(value).style(style).build()
    })
    .debug(name="custom")
    .disabled(true)
  assert_eq(builds.val, 0)
  let app = @runtime.mount(
    fn() { @elements.row().children([item, item]) },
    text_layout_system=layout_system(),
  )
  defer app.dispose()
  ignore(app.record_scene(size=Size(width=100.0, height=80.0)))
  let nodes = app.snapshot().unwrap().tree.nodes
  assert_eq(builds.val, 2)
  assert_not_eq(nodes[1].id, nodes[2].id)
  assert_eq(nodes[1].debug_name, Some("custom"))
  assert_true(nodes[2].disabled)
}

///|
priv struct CustomRow(Array[&@view.Content])

///|
impl @view.Parent for CustomRow with fn children(self, items) {
  CustomRow(self.0 + items)
}

///|
test "a custom styled parent supports child and children in insertion order" {
  let base = @elements.styled(CustomRow([]), fn(row, style : @style.FlexStyle) {
    @elements.row().style(style).children(row.0).build()
  }).child(@elements.text("First"))
  let extended = base
    .style(@style.FlexStyle().height(32.0))
    .children([@elements.box(), @elements.stack()])
  let app = @runtime.mount(
    fn() { @elements.column().children([extended, base]) },
    text_layout_system=layout_system(),
  )
  defer app.dispose()
  ignore(app.record_scene(size=Size(width=100.0, height=80.0)))
  let nodes = app.snapshot().unwrap().tree.nodes
  assert_eq(nodes.iter().map(n => n.component_name).to_array(), [
    "Column", "Row", "Text", "Box", "Stack", "Row", "Text",
  ])
  assert_eq(nodes[1].frame.size.height, 32.0)
}

///|
test "build_with renders once before outer properties and preserves the builder" {
  let renders = Ref(0)
  let finishes = Ref(0)
  let item = @elements.styled("Mail", fn(label, style : @style.TextStyle) {
    renders.val += 1
    @elements.text(label).style(style).build()
  }).disabled(true)
  let result = item.build_with(fn(child, props) {
    guard child.is_enabled_path([]) else {
      abort("properties applied before finish")
    }
    finishes.val += 1
    props.apply(child)
  })
  assert_eq(renders.val, 1)
  assert_eq(finishes.val, 1)
  assert_false(result.is_enabled_path([]))
  let ordinary = item.build()
  assert_false(ordinary.is_enabled_path([]))
  assert_not_eq(ordinary.node_id(), result.node_id())
  assert_eq(renders.val, 2)
  assert_eq(finishes.val, 1)
}

///|
test "style merges declarations without changing a shared builder" {
  let base = @elements.box().style(@style.BoxStyle().width(30.0).height(10.0))
  let tree = @elements.row()
    .style(@elements.FlexStyle().align_items(Start))
    .children([base, base.style(@style.BoxStyle().height(20.0))])
  let system = layout_system()
  let root = @runtime.mount(fn() { tree }, text_layout_system=system)
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=320.0, height=200.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].frame.size, Size(width=30.0, height=10.0))
  assert_eq(nodes[2].frame.size, Size(width=30.0, height=20.0))
}

///|
test "nested containers preserve scroll offset" {
  let offset = @reactive.signal(0.0)
  let item = @elements.fill_box(30.0)
  let body = @elements.column().children([item, item, item])
  let tree = @elements.scroll_view(body).offset(offset)
  let root = @runtime.mount(fn() { tree }, text_layout_system=layout_system())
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
  let root = @runtime.mount(fn() { tree }, text_layout_system=layout_system())
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=120.0, height=50.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes.iter().map(n => n.component_name).to_array(), [
    "Stack", "Fragment", "Text", "Box",
  ])
  count.set(2)
  assert_eq(root.dirty(), NeedsLayout)
}

///|
test "app builds mixed content in reactive branches and keyed rows" {
  let visible = @reactive.signal(false)
  let items = @reactive.signal([1, 2])
  let builds = Ref(0)
  let app = @runtime.App(content=fn() {
    @elements.column().child(
      @view.show(fn() { visible.get() }, fn() {
        @elements.row().child(
          @view.for_each(fn() { items.get() }, n => n, fn(get) {
            builds.val += 1
            @elements.text(get().to_string())
          }),
        )
      }),
    )
  })
  let root = app.mount(text_layout_system=layout_system())
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=50.0)
  ignore(root.record_scene(size~))
  assert_eq(builds.val, 0)
  visible.set(true)
  ignore(root.record_scene(size~))
  assert_eq(builds.val, 2)
  items.set([2, 1, 3])
  ignore(root.record_scene(size~))
  assert_eq(builds.val, 3)
  visible.set(false)
  ignore(root.record_scene(size~))
  items.set([4])
  ignore(root.record_scene(size~))
  assert_eq(builds.val, 3)
}

///|
test "type erased content can cross the root boundary" {
  let content : &@view.Content = @elements.text("Hello")
  let root = @runtime.mount(
    fn() { content },
    text_layout_system=layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=100.0, height=40.0)))
  assert_eq(root.snapshot().unwrap().tree.nodes[0].component_name, "Text")
}

///|
priv struct TrackedContent(Ref[Int32])

///|
impl @view.Content for TrackedContent with fn build(self) {
  self.0.val += 1
  @reactive.on_cleanup(fn() { self.0.val -= 1 })
  @elements.text("Body").build()
}

///|
test "overlay builds content only while open and disposes its scope on close" {
  let live = Ref(0)
  let open = @reactive.signal(false)
  let root = @fixture.mount(
    fn() {
      @view.popup(@view.interactive(@elements.text("Open").build()), open~, fn(
        _,
      ) {
        @view.Content::build(TrackedContent(live))
      })
    },
    text_layout_system=layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=80.0)
  ignore(root.record_scene(size~))
  assert_eq(live.val, 0)
  open.set(true)
  ignore(root.record_scene(size~))
  assert_eq(live.val, 1)
  open.set(false)
  ignore(root.record_scene(size~))
  assert_eq(live.val, 0)
}
