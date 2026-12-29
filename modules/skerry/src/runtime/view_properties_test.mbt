///|
priv struct CustomContent {
  live : Ref[Int32]
  properties : @view.ViewProperties
}

///|
test "constant disabled sources compose before mounting" {
  for inner in [true, false] {
    for outer in [true, false] {
      let child = @typed.text("x").disabled(inner)
      let properties : @view.ViewProperties = Default::default()
      let view = properties.disabled(outer).apply_interactive(child.build())
      assert_eq(view.is_enabled_path([]), !(inner || outer))
    }
  }
  let child = @typed.text("x").disabled(true)
  let properties : @view.ViewProperties = Default::default()
  let view = properties
    .disabled(@reactive.signal(false))
    .apply_interactive(child.build())
  assert_false(view.is_enabled_path([]))
}

///|
test "custom key handler runs before the fallback repeat guard" {
  let props : @view.ViewProperties = Default::default()
  let calls = Ref(0)
  let keys = Ref(0)
  let view = props.apply_interactive(
    @typed.text("x").build(),
    activate=fn() { calls.val += 1 },
    handle_key_down=fn(event) {
      keys.val += 1
      if event.key == KeyEnter && !event.repeat {
        KeyHandled
      } else {
        KeyIgnored
      }
    },
  )
  for key in [@foundation.KeySpace, KeyEnter] {
    assert_true(view.key_down_path([], @foundation.KeyEvent(key~, repeat=true)))
    assert_eq(calls.val, 0)
  }
  assert_true(view.key_down_path([], test_key_event(KeyEnter)))
  assert_eq(calls.val, 0)
  assert_true(view.key_down_path([], test_key_event(KeySpace)))
  assert_eq(calls.val, 1)
  assert_eq(keys.val, 4)
}

///|
impl @view.Element for CustomContent with fn properties(self) {
  self.properties
}

///|
impl @view.Element for CustomContent with fn with_properties(self, properties) {
  { ..self, properties, }
}

///|
impl @view.Content for CustomContent with fn build(self) {
  self.live.val += 1
  @reactive.on_cleanup(fn() { self.live.val -= 1 })
  self.properties.apply(
    @typed.box().style(@style.BoxStyle().width(30.0).height(20.0)).build(),
  )
}

///|
extend CustomContent with @view.Element::{debug, component, translated, clip}

///|
impl @view.Interactive for CustomContent

///|
extend CustomContent with @view.Interactive::{on_click}

///|
test "applying common properties keeps custom interactive handlers" {
  let clicks = Ref(0)
  let item = CustomContent::{ live: Ref(0), properties: Default::default(), }
    .on_click(fn() { clicks.val += 1 })
    .debug(name="custom")
  let root = @runtime.mount(
    fn() { item },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=100.0, height=60.0)
  ignore(root.record_scene(size~))
  assert_true(root.click_at(size~, point=Point(x=2.0, y=2.0)))
  assert_eq(clicks.val, 1)
  ignore(root.record_scene(size~))
  assert_eq(root.snapshot().unwrap().tree.nodes[0].debug_name, Some("custom"))
}

///|
test "content decorations run in the branch scope and keep their order" {
  let live = Ref(0)
  let visible = @reactive.signal(false)
  let source = @diagnostics.SourceLocation(file="item.mbt", line=4)
  let item : CustomContent = CustomContent::{
      live,
      properties: Default::default(),
    }
    .debug(name="body")
    .component("Card")
    .debug(name="summary", source~)
    .component("Panel")
    .debug(name="outer")
    .translated(Point(x=50.0, y=40.0))
    .translated(Point(x=10.0, y=5.0))
    .clip()
  assert_eq(live.val, 0)
  let root = @runtime.mount(
    fn() {
      @view.show(fn() { visible.get() }, fn() {
        @typed.row().children([item, item])
      })
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=80.0)
  ignore(root.record_scene(size~))
  assert_eq(live.val, 0)
  visible.set(true)
  ignore(root.record_scene(size~))
  assert_eq(live.val, 2)
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes.length(), 4)
  assert_not_eq(nodes[2].id, nodes[3].id)
  assert_not_eq(nodes[2].components[0].id, nodes[3].components[0].id)
  let node = nodes[2]
  assert_eq(node.debug_name, Some("body"))
  assert_eq(node.components[0].name, "Panel")
  assert_eq(node.components[0].debug_name, Some("outer"))
  assert_eq(node.components[1].name, "Card")
  assert_eq(node.components[1].debug_name, Some("summary"))
  assert_eq(node.components[1].source, Some(source))
  assert_eq(node.frame.origin, Point(x=10.0, y=5.0))
  assert_eq(node.clip, node.frame)
  visible.set(false)
  ignore(root.record_scene(size~))
  assert_eq(live.val, 0)
}

///|
test "properties and handlers preserve the concrete builder in either order" {
  let clicks = Ref(0)
  let base = @controls.button("Save").on_click(fn() { clicks.val += 1 })
  let save : @headless.Button = base
    .debug(name="save")
    .clip()
    .style(@style.FlexStyle().height(32.0))
    .on_click(fn() { clicks.val += 10 })
  let root = @runtime.mount(
    fn() { @typed.column().component("Form").children([save, base]) },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=240.0, height=180.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].components[0].debug_name, Some("save"))
  assert_eq(nodes[1].frame.size.height, 32.0)
  assert_eq(nodes[3].components[0].debug_name, None)
  for index in [1, 3] {
    let origin = nodes[index].frame.origin
    assert_true(
      root.click_at(size~, point=Point(x=origin.x + 2.0, y=origin.y + 2.0)),
    )
  }
  assert_eq(clicks.val, 11)
}
