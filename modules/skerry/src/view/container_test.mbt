///|
test "custom containers preserve child identity, sizing and input" {
  let clicks = Ref(0)
  let row = @elements.fill_box(24.0)
  let root = @runtime.mount(
    fn() {
      @view.container(
        [row, @elements.box(style=@style.BoxStyle().height(16.0))],
        layout=Flex(Vertical),
        style=@style.FlexStyle().spacing(4.0),
        component_name="Panel",
        events=@view.ElementEvents(on_click=fn() { clicks.val += 1 }),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=100.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[0].component_name, "Panel")
  assert_eq(Some(nodes[1].id), row.node_id_at_path([]))
  assert_eq(nodes[1].frame.size, Size(width=120.0, height=24.0))
  assert_eq(nodes[2].frame.origin.y, 28.0)
  assert_eq(nodes[2].frame.size.height, 16.0)
  assert_true(root.click_at(size~, point=Point(x=2.0, y=2.0)))
  assert_eq(clicks.val, 1)
}

///|
test "a stack honors its own dimensions inside a flex parent" {
  let panel = @view.container(
    [@elements.box(style=@style.BoxStyle().width(10.0).height(8.0))],
    layout=Stack,
    style=@style.BoxStyle().width(70.0).height(32.0),
  )
  let root = @runtime.mount(
    fn() {
      @elements.column(style=@elements.FlexStyle().align_items(Start), [
        panel,
        @elements.fill_box(16.0),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=180.0, height=100.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].frame.size, Size(width=70.0, height=32.0))
  assert_eq(nodes[3].frame.origin.y, 32.0)
}
