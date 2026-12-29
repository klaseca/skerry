///|
test "popup revalidates the trigger branch after an opening proposal" {
  let blocked = @reactive.signal(false)
  let model = @reactive.signal(false)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root()
      .open(model)
      .on_change(fn(_) { blocked.set(true) })
      .children([
        @typed.column()
        .disabled(blocked)
        .child(
          @headless.Popup::trigger()
          .style(@typed.FlexStyle().width(100.0).height(32.0))
          .child(@typed.text("Open")),
        ),
        @headless.Popup::content().child(@typed.text("Body")),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  assert_true(
    ui.click_at(size=Size(width=400.0, height=300.0), point=Point(x=5.0, y=5.0)),
  )
  assert_true(blocked.peek())
  assert_false(model.peek())
  blocked.set(false)
  assert_true(ui.view().overlay_targets().is_empty())
}

///|
test "popup focuses each new opening and restores the replacement trigger" {
  let key = @reactive.signal(1)
  let model = @reactive.signal(true)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root()
      .open(model)
      .children([
        @view.for_each(fn() { [key.get()] }, k => k, fn(get) {
          @headless.Popup::trigger()
          .debug(name="trigger-\{get()}")
          .child(@typed.text("Open"))
        }),
        @headless.Popup::content().child(
          @headless.Button::root()
          .debug(name="action")
          .child(@typed.text("Body")),
        ),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  let size = @foundation.Size(width=400.0, height=300.0)
  fn check_focus(name : String) raise {
    ignore(ui.record_scene(size~))
    assert_true(
      ui.snapshot().unwrap().tree.nodes.any(n => {
        n.debug_name == Some(name) && n.state.focused
      }),
    )
  }
  check_focus("action")
  key.set(2)
  check_focus("action")
  @reactive.during_update(fn() {
    model.set(false)
    model.set(true)
  })
  check_focus("action")
  assert_true(ui.key_down(test_key_event(KeyEscape)))
  assert_false(model.peek())
  check_focus("trigger-2")
}

///|
test "initially open popup mounts once in either declaration order" {
  for trigger_first in [true, false] {
    let model = @reactive.signal(true)
    let builds = Ref(0)
    let ui = @runtime.mount(
      fn() {
        let trigger = @headless.Popup::trigger().child(@typed.text("Open"))
        let panel = @headless.Popup::content().child(
          @view.show(fn() { true }, fn() {
            builds.val += 1
            @headless.Button::root().child(@typed.text("Action"))
          }),
        )
        let root = @headless.Popup::root().open(model)
        if trigger_first {
          root.children([trigger, panel])
        } else {
          root.children([panel, trigger])
        }
      },
      text_layout_system=test_text_layout_system(),
    )
    defer ui.dispose()
    assert_eq(ui.view().overlay_targets().length(), 1)
    assert_eq(builds.val, 1)
    assert_true(ui.key_down(test_key_event(KeyEscape)))
    assert_false(model.peek())
  }
}

///|
test "popup proposals can veto trigger, escape and outside presses" {
  let model = @reactive.signal(false)
  let blocked = @reactive.signal(true)
  let veto = Ref(true)
  let changes = []
  let clicks = Ref(0)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root()
      .open(model)
      .on_change(fn(event) {
        changes.push(event.value)
        if veto.val {
          event.prevent_default()
        }
      })
      .children([
        @headless.Popup::trigger()
        .on_click(fn() { clicks.val += 1 })
        .style(@typed.FlexStyle().width(100.0).height(32.0))
        .child(@typed.text("Open")),
        @headless.Popup::content().disabled(blocked).child(@typed.text("Body")),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  let size = @foundation.Size(width=400.0, height=300.0)
  let point = @foundation.Point(x=5.0, y=5.0)
  assert_true(ui.click_at(size~, point~))
  assert_eq(changes.length(), 0)
  blocked.set(false)
  assert_true(ui.click_at(size~, point~))
  assert_false(model.peek())
  veto.val = false
  assert_true(ui.click_at(size~, point~))
  assert_true(model.peek())
  assert_eq(clicks.val, 3)
  veto.val = true
  assert_true(ui.key_down(test_key_event(KeyEscape)))
  assert_true(model.peek())
  assert_true(ui.click_at(size~, point=Point(x=350.0, y=240.0)))
  assert_true(model.peek())
  veto.val = false
  assert_true(ui.key_down(test_key_event(KeyEscape)))
  assert_false(model.peek())
  assert_eq(changes, [true, true, false, false, false])
}

///|
test "external popup state survives missing parts and drives placement without proposals" {
  let model = @reactive.signal(true)
  let trigger = @reactive.signal(false)
  let content = @reactive.signal(true)
  let events = Ref(0)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root()
      .open(model)
      .on_change(fn(_) { events.val += 1 })
      .children([
        @view.show(fn() { content.get() }, fn() {
          @headless.Popup::content()
          .placement(RightStart)
          .gap(12.0)
          .match_anchor_width(true)
          .focus(false)
          .debug(name="body")
          .child(@typed.text("Body"))
        }),
        @view.show(fn() { trigger.get() }, fn() {
          @headless.Popup::trigger()
          .style(@typed.FlexStyle().width(100.0).height(32.0))
          .child(@typed.text("Open"))
        }),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  assert_true(ui.view().overlay_targets().is_empty())
  trigger.set(true)
  let size = @foundation.Size(width=400.0, height=300.0)
  ignore(ui.record_scene(size~))
  assert_true(
    ui.snapshot().unwrap().tree.nodes.any(n => {
      n.debug_name == Some("body") &&
      n.frame.origin.x == 112.0 &&
      n.frame.size.width == 100.0
    }),
  )
  for part in [trigger, content, model] {
    part.set(false)
    assert_true(ui.view().overlay_targets().is_empty())
    part.set(true)
    assert_eq(ui.view().overlay_targets().length(), 1)
  }
  assert_eq(events.val, 0)
}

///|
test "popup discards a proposal when its handler removes the surface" {
  let model = @reactive.signal(false)
  let content = @reactive.signal(true)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root()
      .open(model)
      .on_change(fn(_) { content.set(false) })
      .children([
        @headless.Popup::trigger()
        .style(@typed.FlexStyle().width(100.0).height(32.0))
        .child(@typed.text("Open")),
        @view.show(fn() { content.get() }, fn() {
          @headless.Popup::content().child(@typed.text("Body"))
        }),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  assert_true(
    ui.click_at(size=Size(width=400.0, height=300.0), point=Point(x=5.0, y=5.0)),
  )
  assert_false(content.peek())
  assert_false(model.peek())
}

///|
test "popup anchors at a nested trigger and restores keyboard focus" {
  let disabled = @reactive.signal(false)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root().children([
        @typed.row().children([
          @typed.box().style(@style.BoxStyle().width(60.0)),
          @headless.Popup::trigger()
          .debug(name="anchor")
          .disabled(disabled)
          .style(@typed.FlexStyle().width(100.0).height(32.0))
          .child(@typed.text("Open")),
        ]),
        @headless.Popup::content()
        .debug(name="surface")
        .style(@typed.FlexStyle().width(150.0))
        .child(@headless.Button::root().child(@typed.text("Action"))),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  let size = @foundation.Size(width=400.0, height=300.0)
  fn frame(name : String) -> @foundation.Rect? {
    ignore(ui.record_scene(size~))
    for node in ui.snapshot().unwrap().tree.nodes {
      if node.debug_name == Some(name) {
        return Some(node.frame)
      }
    }
    None
  }
  let anchor = frame("anchor").unwrap()
  assert_eq(anchor.origin.x, 60.0)
  assert_true(ui.key_down(test_key_event(KeyTab)))
  assert_true(ui.key_down(test_key_event(KeySpace)))
  ignore(ui.key_up(test_key_event(KeySpace)))
  let surface = frame("surface").unwrap()
  assert_eq(surface.origin.x, anchor.origin.x)
  assert_eq(surface.size.width, 150.0)
  assert_true(surface.origin.y >= anchor.origin.y + anchor.size.height)
  assert_true(ui.key_down(test_key_event(KeyEscape)))
  assert_true(frame("surface") is None)
  assert_true(
    ui.snapshot().unwrap().tree.nodes
    .iter()
    .any(n => n.debug_name == Some("anchor") && n.state.focused),
  )
  disabled.set(true)
  ignore(ui.click_at(size~, point=Point(x=65.0, y=5.0)))
  assert_true(frame("surface") is None)
}

///|
test "conditional keyed popup parts replace open instances without gaps or stale registrations" {
  let visible = @reactive.signal(false)
  let anchor = @reactive.signal(1)
  let surface = @reactive.signal(1)
  let system = test_text_layout_system()
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root().child(
        @typed.row()
        .style(@typed.FlexStyle().spacing(10.0))
        .children([
          @typed.row().style(@typed.FlexStyle().width(60.0).height(12.0)),
          @view.show(fn() { visible.get() }, fn() {
            @view.for_each(fn() { [surface.get()] }, k => k, fn(get) {
              @headless.Popup::content()
              .debug(name="surface-\{get()}")
              .child(@typed.text("body"))
            })
          }),
          @view.for_each(fn() { [anchor.get()] }, k => k, fn(_) {
            @headless.Popup::trigger()
            .debug(name="trigger")
            .style(@typed.FlexStyle().width(120.0).height(32.0))
            .child(@typed.text("Open"))
          }),
        ]),
      )
    },
    text_layout_system=system,
  )
  defer ui.dispose()
  let size = @foundation.Size(width=400.0, height=300.0)
  fn check(expected : String?) raise {
    ignore(ui.record_scene(size~))
    let nodes = ui.snapshot().unwrap().tree.nodes
    assert_true(
      nodes
      .iter()
      .any(n => n.debug_name == Some("trigger") && n.frame.origin.x == 70.0),
    )
    for name in ["surface-1", "surface-2"] {
      assert_eq(
        nodes.iter().any(n => n.debug_name == Some(name)),
        expected == Some(name),
      )
    }
  }
  fn click() raise {
    assert_true(ui.click_at(size~, point=Point(x=75.0, y=5.0)))
  }
  check(None)
  visible.set(true)
  check(None)
  click()
  check(Some("surface-1"))
  surface.set(2)
  check(None)
  click()
  check(Some("surface-2"))
  anchor.set(2)
  check(None)
  click()
  check(Some("surface-2"))
  visible.set(false)
  check(None)
}

///|
priv struct ScopedSurface {
  key : @reactive.Context[String]
  visible : @reactive.Signal[Bool]
  count : Ref[Int32]
}

///|
priv struct ReadContext {
  key : @reactive.Context[String]
  count : Ref[Int32]
}

///|
impl @view.Content for ReadContext with fn build(self) {
  self.count.val += 1
  @reactive.on_cleanup(fn() { self.count.val -= 1 })
  @typed.text(self.key.get()).debug(name=self.key.get()).build()
}

///|
impl @view.Content for ScopedSurface with fn build(self) {
  @reactive.provide([self.key.provide("declaration")], fn() {
    @view.show(fn() { self.visible.get() }, fn() {
      @typed.column().child(
        @headless.Popup::content().child(ReadContext::{
          key: self.key,
          count: self.count,
        }),
      )
    }).build()
  })
}

///|
test "popup rebuilds nested content and its style scope on each opening" {
  let live = Ref(0)
  let builds = Ref(0)
  let body = @view.style_scope(fn() {
    builds.val += 1
    live.val += 1
    @reactive.on_cleanup(fn() { live.val -= 1 })
    @typed.text("Body").debug(name="body")
  })
  let popup = @headless.Popup::root().children([
    @headless.Popup::trigger()
    .style(@typed.FlexStyle().width(100.0).height(32.0))
    .child(@typed.text("Open")),
    @headless.Popup::content().child(@typed.column().child(body)),
  ])
  let system = test_text_layout_system()
  let ui = @runtime.mount(fn() { popup }, text_layout_system=system)
  defer ui.dispose()
  let size = @foundation.Size(width=300.0, height=250.0)
  assert_eq(builds.val, 0)
  let ids = []
  for i in 0..<2 {
    assert_true(ui.click_at(size~, point=Point(x=5.0, y=5.0)))
    ignore(ui.record_scene(size~))
    assert_eq(builds.val, i + 1)
    assert_eq(live.val, 1)
    for node in ui.snapshot().unwrap().tree.nodes {
      if node.debug_name == Some("body") {
        ids.push(node.id)
      }
    }
    assert_true(ui.key_down(KeyEvent(key=KeyEscape)))
    assert_eq(live.val, 0)
  }
  assert_eq(ids.length(), 2)
  assert_not_eq(ids[0], ids[1])
}

///|
test "a conditional surface inherits its own providers and cleans up on removal" {
  let visible = @reactive.signal(false)
  let key = @reactive.Context("anchor")
  let count = Ref(0)
  let popup = @headless.Popup::root().children([
    @headless.Popup::trigger()
    .style(@typed.FlexStyle().width(100.0).height(32.0))
    .child(@typed.text("Open")),
    ScopedSurface::{ key, visible, count, },
  ])
  let system = test_text_layout_system()
  let ui = @runtime.mount(fn() { popup }, text_layout_system=system)
  let size = @foundation.Size(width=300.0, height=250.0)
  let point = @foundation.Point(x=5.0, y=5.0)
  ignore(ui.click_at(size~, point~))
  assert_eq(count.val, 0)
  visible.set(true)
  assert_true(ui.click_at(size~, point~))
  ignore(ui.record_scene(size~))
  assert_eq(count.val, 1)
  assert_true(
    ui.snapshot().unwrap().tree.nodes
    .iter()
    .any(n => n.debug_name == Some("declaration")),
  )
  visible.set(false)
  ignore(ui.record_scene(size~))
  assert_eq(count.val, 0)
  visible.set(true)
  assert_true(ui.click_at(size~, point~))
  assert_eq(count.val, 1)
  ui.dispose()
  assert_eq(count.val, 0)
}

///|
test "popup content inherits live theme from declaration rather than trigger" {
  let theme = @reactive.signal(
    @style.Theme(font=@foundation.FontSpec::default().size(37.0)),
  )
  let observed = Ref(0.0)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root().children([
        @view.style_scope(light_theme=theme, fn() {
          @headless.Popup::content().child(
            @view.show(
              fn() {
                observed.val = @environment.current_theme().font.point_size()
                true
              },
              fn() { @typed.text("Body").debug(name="body") },
            ),
          )
        }),
        @headless.Popup::trigger()
        .style(@typed.FlexStyle().width(100.0).height(32.0))
        .child(@typed.text("Open")),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  let size = @foundation.Size(width=400.0, height=300.0)
  assert_true(ui.click_at(size~, point=Point(x=5.0, y=5.0)))
  let ids = []
  for points in [37.0, 23.0] {
    if points == 23.0 {
      theme.set(@style.Theme(font=@foundation.FontSpec::default().size(points)))
    }
    ignore(ui.record_scene(size~))
    assert_eq(observed.val, points)
    for node in ui.snapshot().unwrap().tree.nodes {
      if node.debug_name == Some("body") {
        ids.push(node.id)
        assert_eq(node.theme.font.point_size(), points)
        assert_eq(
          node.computed_style.unwrap().font.unwrap().point_size(),
          points,
        )
      }
    }
  }
  assert_eq(ids.length(), 2)
  assert_eq(ids[0], ids[1])
}

///|
test "popup respects disabled ancestors of both parts before and after opening" {
  let blocked = @reactive.signal(true)
  let anchor_blocked = @reactive.signal(false)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root().children([
        @typed.column()
        .disabled(anchor_blocked)
        .child(
          @headless.Popup::trigger()
          .style(@typed.FlexStyle().width(100.0).height(32.0))
          .child(@typed.text("Open")),
        ),
        @typed.column()
        .disabled(blocked)
        .child(
          @headless.Popup::content().child(
            @headless.Button::root().child(@typed.text("Body")),
          ),
        ),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  let size = @foundation.Size(width=400.0, height=300.0)
  let point = @foundation.Point(x=5.0, y=5.0)
  ignore(ui.click_at(size~, point~))
  blocked.set(false)
  assert_true(ui.view().overlay_targets().is_empty())
  assert_true(ui.click_at(size~, point~))
  let target = ui.view().overlay_targets()[0]
  let action = ui.view().overlay_tab_paths(target)[0]
  for disabled in [blocked, anchor_blocked] {
    disabled.set(true)
    assert_true(ui.view().overlay_targets().is_empty())
    assert_false(ui.view().is_enabled_path(action))
    ignore(ui.record_scene(size~))
    assert_true(
      ui.snapshot().unwrap().tree.nodes
      .iter()
      .any(n => n.id == target.node_id && n.disabled),
    )
    disabled.set(false)
    assert_eq(ui.view().overlay_targets()[0].node_id, target.node_id)
    assert_true(ui.view().is_enabled_path(action))
  }
}

///|
test "popup text inherits the color at its declaration" {
  let color = @foundation.Color::rgb(r=230, g=34, b=90)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root().children([
        @headless.Popup::trigger()
        .style(@typed.FlexStyle().width(100.0).height(32.0))
        .child(@typed.text("Open")),
        @typed.column()
        .style(@style.FlexStyle().color(color))
        .children([
          @typed.text("Sibling"),
          @headless.Popup::content().child(
            @typed.text("Body").debug(name="popup-text"),
          ),
        ]),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  let size = @foundation.Size(width=300.0, height=200.0)
  assert_true(ui.click_at(size~, point=Point(x=5.0, y=5.0)))
  let renderer = StyleRecorder()
  ui.paint(renderer, size~)
  assert_eq(renderer.text.length(), 3)
  assert_eq(renderer.text[1].color, color)
  assert_eq(renderer.text[2].color, color)
  assert_true(
    ui.snapshot().unwrap().tree.nodes.any(node => {
      node.debug_name == Some("popup-text") &&
      node.computed_style.unwrap().color == Some(color)
    }),
  )
}

///|
test "popup content disabled gates activation and visibility" {
  let blocked = @reactive.signal(true)
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root().children([
        @headless.Popup::trigger()
        .style(@typed.FlexStyle().width(100.0).height(32.0))
        .child(@typed.text("Open")),
        @headless.Popup::content().disabled(blocked).child(@typed.text("Body")),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  let size = @foundation.Size(width=300.0, height=200.0)
  ignore(ui.click_at(size~, point=Point(x=5.0, y=5.0)))
  blocked.set(false)
  assert_eq(ui.view().overlay_targets().length(), 0)
  assert_true(ui.click_at(size~, point=Point(x=5.0, y=5.0)))
  assert_eq(ui.view().overlay_targets().length(), 1)
  blocked.set(true)
  assert_eq(ui.view().overlay_targets().length(), 0)
  blocked.set(false)
  assert_eq(ui.view().overlay_targets().length(), 1)
}

///|
test "nested popups dismiss in order" {
  let ui = @runtime.mount(
    fn() {
      @headless.Popup::root().children([
        @headless.Popup::trigger().child(@typed.text("Outer")),
        @headless.Popup::content().child(
          @headless.Popup::root().children([
            @headless.Popup::trigger().child(@typed.text("Inner")),
            @headless.Popup::content().child(
              @headless.Button::root().child(@typed.text("Action")),
            ),
          ]),
        ),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer ui.dispose()
  assert_true(ui.key_down(test_key_event(KeyTab)))
  for n in [1, 2] {
    assert_true(ui.key_down(test_key_event(KeySpace)))
    ignore(ui.key_up(test_key_event(KeySpace)))
    assert_eq(ui.view().overlay_targets().length(), n)
  }
  for n in [1, 0] {
    assert_true(ui.key_down(test_key_event(KeyEscape)))
    assert_eq(ui.view().overlay_targets().length(), n)
  }
}
