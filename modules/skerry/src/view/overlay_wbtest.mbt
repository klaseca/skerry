///|
priv struct FixedOverlay {
  frame : @foundation.Rect
  behavior : @foundation.OverlayBehavior
}

///|
impl OverlayPolicy for FixedOverlay with fn layout(
  self,
  crater,
  _viewport,
  _anchor_width,
) {
  with_node_style(crater, force_size(crater.style, self.frame.size))
}

///|
impl OverlayPolicy for FixedOverlay with fn origin(
  self,
  _anchor,
  _size,
  _viewport,
) {
  self.frame.origin
}

///|
impl OverlayPolicy for FixedOverlay with fn contains(
  _self,
  surface,
  _trigger,
  point,
) {
  clip_contains(surface.clip.intersect(surface.frame), point) &&
  point.x >= surface.frame.origin.x + surface.frame.size.width * 0.5
}

///|
impl OverlayPolicy for FixedOverlay with fn behavior(self) {
  self.behavior
}

///|
fn policy_overlay(
  open : @reactive.Signal[Bool],
  behavior : @foundation.OverlayBehavior,
  content : () -> View,
) -> View {
  let (anchor, surface, state) = overlay_session(
    @fixture.box(style=@style.BoxStyle().width(20.0).height(10.0)),
    Some(open),
    Manual,
    None,
    fn(_close) { content() },
  )
  overlay_view(
    anchor,
    surface,
    {
      policy: FixedOverlay::{
        frame: @foundation.Rect(x=80.0, y=40.0, width=110.0, height=60.0),
        behavior,
      },
      trigger: Ref(Some(anchor.node.id)),
      anchor_path: [],
      dismiss: fn() { state.change(false) },
    },
    "PolicyLayer",
  )
}

///|
fn policy_text_system() -> @text.TextLayoutSystem {
  @text.TextLayoutSystem::from_metrics(
    TextMetricsProvider(measure=fn(input) {
      let length = input.text.char_length()
      TextMetrics(
        width=length.to_double() * 8.0,
        line_height=16.0,
        baseline=12.0,
        caret_positions=Array::makei(length + 1, i => i.to_double() * 8.0),
      )
    }),
  )
}

///|
test "an additional overlay policy controls layout position and dismissal geometry" {
  let scope = @reactive.Scope::root()
  defer scope.dispose()
  let frame = @foundation.Rect(x=80.0, y=40.0, width=110.0, height=60.0)
  let view = scope.run(fn() {
    let (anchor, surface, state) = overlay_session(
      @fixture.box(style=@style.BoxStyle().width(20.0).height(10.0)),
      Some(@reactive.signal(true)),
      Manual,
      None,
      fn(_close) { empty() },
    )
    overlay_view(
      anchor,
      surface,
      {
        policy: FixedOverlay::{
          frame,
          behavior: @foundation.OverlayBehavior(),
        },
        trigger: Ref(Some(anchor.node.id)),
        anchor_path: [],
        dismiss: fn() { state.change(false) },
      },
      "FixedOverlay",
    )
  })
  let layout = LayoutState(
    text_layout_system=@text.TextLayoutSystem::from_metrics(
      TextMetricsProvider(measure=fn(_) {
        TextMetrics(width=0.0, line_height=10.0, baseline=8.0, caret_positions=[])
      }),
    ),
  )
  defer layout.dispose()
  let stop = scope.run(fn() {
    view.mount_reactivity(mark_layout_dirty=fn() { layout.invalidate() }, mark_paint_dirty=fn() {
      ()
    })
  })
  defer stop()
  let size = @foundation.Size(width=320.0, height=240.0)
  let target = view.overlay_targets()[0]
  let projection = layout.input_geometry(view, size)
  assert_eq(geometry_at_path(projection, target.path, 0).unwrap().frame, frame)
  assert_eq(target.behavior, @foundation.OverlayBehavior())
  let left = @foundation.Point(x=90.0, y=50.0)
  let right = @foundation.Point(x=180.0, y=50.0)
  for point in [left, right] {
    assert_eq(
      layout.hit_test(view, size~, point~).unwrap().node_id,
      target.node_id,
    )
  }
  assert_false(layout.overlay_contains(view, target, left, size~))
  assert_true(layout.overlay_contains(view, target, right, size~))
  assert_false(
    layout.overlay_contains(
      view,
      target,
      @foundation.Point(x=5.0, y=5.0),
      size~,
    ),
  )
}

///|
test "popup follows its nested translated trigger regardless of declaration order" {
  for first in [true, false] {
    let root = @fixture.mount(
      fn() {
        let pair = popup(
          @fixture.box(style=@style.BoxStyle().width(94.0).height(28.0)).translated(
            Point(x=17.0, y=8.0),
          ),
          open=@reactive.signal(true),
          match_anchor_width=true,
          gap=6.0,
          fn(_) { @fixture.box(style=@style.BoxStyle().height(20.0)) },
        )
        let anchor = @fixture.column(
          [view_from_node(pair.node.children.val[0])],
          style=@style.FlexStyle().align_items(Start),
        )
        let surface = view_from_node(pair.node.children.val[1])
        @fixture.column(
          if first {
            [surface, anchor]
          } else {
            [anchor, surface]
          },
        )
      },
      text_layout_system=policy_text_system(),
    )
    defer root.dispose()
    ignore(root.record_scene(size=Size(width=400.0, height=300.0)))
    let target = root.view().overlay_targets()[0]
    let nodes = root.snapshot().unwrap().tree.nodes
    let frames = Map([])
    for node in nodes {
      frames[node.id] = node.frame
    }
    let trigger = frames[target.trigger_id]
    let surface = frames[target.node_id]
    assert_eq(trigger.size.width, 94.0)
    assert_eq(surface.size.width, trigger.size.width)
    assert_eq(surface.origin.x, trigger.origin.x)
    assert_eq(surface.origin.y, trigger.origin.y + trigger.size.height + 6.0)
  }
}

///|
test "separate and nested surfaces resolve their own layer's anchors" {
  fn parts(width : Double, content : () -> View) -> (View, View) {
    let pair = popup(
      @fixture.box(style=@style.BoxStyle().width(width).height(18.0)),
      open=@reactive.signal(true),
      match_anchor_width=true,
      fn(_) { content() },
    )
    (
      view_from_node(pair.node.children.val[0]),
      view_from_node(pair.node.children.val[1]),
    )
  }
  let root = @fixture.mount(
    fn() {
      let (a, first) = parts(144.0, fn() {
        let (inner, nested) = parts(72.0, fn() {
          @fixture.box(style=@style.BoxStyle().height(10.0))
        })
        @fixture.column(
          [nested, inner],
          style=@style.FlexStyle().align_items(Start),
        )
      })
      let (b, second) = parts(96.0, fn() {
        @fixture.box(style=@style.BoxStyle().height(10.0))
      })
      @fixture.column(
        [second, first, a, b],
        style=@style.FlexStyle().align_items(Start),
      )
    },
    text_layout_system=policy_text_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=400.0, height=300.0)))
  let targets = root.view().overlay_targets()
  assert_eq(targets.length(), 3)
  let layout = LayoutState(text_layout_system=policy_text_system())
  defer layout.dispose()
  let frames = Map([])
  for node in root.snapshot().unwrap().tree.nodes {
    frames[node.id] = node.frame
  }
  for target in targets {
    let trigger = frames[target.trigger_id]
    let surface = frames[target.node_id]
    assert_true(
      layout.overlay_contains(
        root.view(),
        target,
        Point(x=trigger.origin.x + 1.0, y=trigger.origin.y + 1.0),
        size=Size(width=400.0, height=300.0),
      ),
    )
    assert_true(trigger.size.width > 0.0)
    assert_eq(surface.size.width, trigger.size.width)
    assert_eq(surface.origin.y, trigger.origin.y + trigger.size.height + 4.0)
  }
}

///|
test "a detached surface follows trigger ancestors before paint and on re-enable" {
  let blocked = @reactive.signal(false)
  let root = @fixture.mount(
    fn() {
      let pair = popup(
        @fixture.box(style=@style.BoxStyle().width(90.0).height(20.0)),
        open=@reactive.signal(true),
        fn(_) { @controls.button("Action").build() },
      )
      let trigger = view_from_node(pair.node.children.val[0])
      let surface = view_from_node(pair.node.children.val[1])
      @fixture.column([
        surface,
        interactive(@fixture.column([trigger]), disabled=blocked),
      ])
    },
    text_layout_system=policy_text_system(),
  )
  defer root.dispose()
  let view = root.view()
  let size = @foundation.Size(width=300.0, height=200.0)
  let target = view.overlay_targets()[0]
  let layout = LayoutState(text_layout_system=policy_text_system())
  defer layout.dispose()
  let action = view.overlay_tab_paths(target)[0]
  assert_true(view.is_enabled_path(action))
  for disabled in [true, false] {
    blocked.set(disabled)
    assert_eq(view.is_enabled_path(action), !disabled)
    assert_eq(view.overlay_targets().is_empty(), disabled)
    assert_eq(view.overlay_tab_paths(target).is_empty(), disabled)
    assert_eq(view.tab_focus_paths().contains(action), !disabled)
    assert_eq(
      layout.overlay_contains(view, target, Point(x=5.0, y=5.0), size~),
      !disabled,
    )
    ignore(root.record_scene(size~))
    let tree = root.snapshot().unwrap().tree
    assert_true(
      tree.nodes
      .iter()
      .any(n => n.id == target.node_id && n.state.disabled == disabled),
    )
  }
}

///|
test "overlay input follows a keyed trigger move and rejects stale targets after close" {
  let order = @reactive.signal([0, 1])
  let open = @reactive.signal(true)
  let root = @fixture.mount(
    fn() {
      let pair = popup(
        @fixture.box(style=@style.BoxStyle().height(20.0)),
        open~,
        fn(_) { @controls.button("Action").build() },
      )
      let items = @fixture.for_each(fn() { order.get() }, i => i, fn(item) {
        if item() == 0 {
          view_from_node(pair.node.children.val[0])
        } else {
          @fixture.box(style=@style.BoxStyle().height(30.0))
        }
      })
      @fixture.column([view_from_node(pair.node.children.val[1]), items.build()])
    },
    text_layout_system=policy_text_system(),
  )
  defer root.dispose()
  let view = root.view()
  let target = view.overlay_targets()[0]
  let action = view.overlay_tab_paths(target)[0]
  let before = view.path_for_node_id(target.trigger_id)
  order.set([1, 0])
  assert_not_eq(view.path_for_node_id(target.trigger_id), before)
  assert_true(view.is_enabled_path(action))
  assert_eq(view.overlay_targets().length(), 1)
  let size = @foundation.Size(width=300.0, height=200.0)
  let layout = LayoutState(text_layout_system=policy_text_system())
  defer layout.dispose()
  let point = @foundation.Point(x=5.0, y=35.0)
  assert_true(layout.overlay_contains(view, target, point, size~))
  open.set(false)
  layout.invalidate()
  assert_false(layout.overlay_contains(view, target, point, size~))
}

///|
test "an absent or foreign layer trigger cannot activate a surface" {
  for foreign in [false, true] {
    let root = @fixture.mount(
      fn() {
        let pair = popup(@fixture.box(), open=@reactive.signal(true), fn(_) {
          @controls.button("Unreachable").build()
        })
        let surface = view_from_node(pair.node.children.val[1])
        let other = if foreign {
          popup(@fixture.box(), open=@reactive.signal(true), fn(_) {
            view_from_node(pair.node.children.val[0])
          })
        } else {
          empty()
        }
        @fixture.column([surface, other])
      },
      text_layout_system=policy_text_system(),
    )
    defer root.dispose()
    let view = root.view()
    assert_false(view.is_enabled_path([0, 0]))
    assert_eq(view.overlay_targets().length(), if foreign { 1 } else { 0 })
    ignore(root.record_scene(size=Size(width=300.0, height=200.0)))
    assert_true(root.snapshot().unwrap().tree.nodes[1].state.disabled)
  }
}

///|
test "a nonblocking layer can consume Escape and pass outside presses without dismissing" {
  let open = @reactive.signal(true)
  let clicks = Ref(0)
  let root = @fixture.mount(
    fn() {
      @fixture.column([
        @controls.button("background")
        .on_click(fn() { clicks.val += 1 })
        .build(),
        policy_overlay(
          open,
          @foundation.OverlayBehavior(focus=Cycle, escape=Consume),
          fn() { @controls.button("inside").build() },
        ),
      ])
    },
    text_layout_system=policy_text_system(),
  )
  defer root.dispose()
  assert_true(
    root.click_at(
      size=Size(width=320.0, height=240.0),
      point=Point(x=5.0, y=5.0),
    ),
  )
  assert_eq(clicks.val, 1)
  assert_true(open.get())
  assert_true(root.key_down(KeyEvent(key=KeyEscape)))
  assert_true(open.get())
  assert_true(root.key_down(KeyEvent(key=KeyEnter)))
  assert_eq(clicks.val, 2)
}

///|
// test "pointer blocking can preserve background keyboard focus and cancels background capture" {
//   let open = @reactive.signal(false)
//   let value = @reactive.signal("")
//   let cancels = Ref(0)
//   let root = @fixture.mount(
//     fn() {
//       @elements.column([
//         @legacy.text_input(value~, on_pointer_cancel=fn() { cancels.val += 1 }),
//         policy_overlay(
//           open,
//           @foundation.OverlayBehavior(pointer=BlockOutside),
//           fn() { empty() },
//         ),
//       ])
//     },
//     text_layout_system=policy_text_system(),
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=320.0, height=240.0)
//   let point = @foundation.Point(x=5.0, y=5.0)
//   assert_true(root.pointer_down(size~, point~))
//   open.set(true)
//   assert_eq(cancels.val, 1)
//   assert_true(root.text_input("a"))
//   assert_false(root.pointer_up(size~, point~))
//   assert_true(root.click_at(size~, point~))
//   assert_true(root.text_input("b"))
//   assert_eq(value.get(), "ab")
//   assert_true(open.get())
// }

///|
// test "focus containment can permit background clicks without transferring or clearing focus" {
//   let open = @reactive.signal(true)
//   let value = @reactive.signal("")
//   let clicks = Ref(0)
//   let root = @fixture.mount(
//     fn() {
//       @elements.column([
//         @controls.button("background")
//         .on_click(fn() { clicks.val += 1 })
//         .build(),
//         element(
//           style=@style.BoxStyle().height(20.0),
//           painter=Painter::empty(),
//           events=ElementEvents(hit_testable=true, on_click=fn() {
//             clicks.val += 1
//           }),
//         ),
//         policy_overlay(
//           open,
//           @foundation.OverlayBehavior(focus=Contain, escape=Consume),
//           fn() { @legacy.text_input(value~) },
//         ),
//       ])
//     },
//     text_layout_system=policy_text_system(),
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=320.0, height=240.0)
//   assert_true(root.text_input("a"))
//   assert_true(root.click_at(size~, point=Point(x=5.0, y=5.0)))
//   assert_eq(clicks.val, 1)
//   assert_true(root.text_input("b"))
//   assert_true(root.click_at(size~, point=Point(x=5.0, y=40.0)))
//   assert_eq(clicks.val, 2)
//   assert_false(root.click_at(size~, point=Point(x=300.0, y=200.0)))
//   assert_true(root.text_input("c"))
//   assert_eq(value.get(), "abc")
//   assert_true(root.key_down(KeyEvent(key=KeyTab)))
//   assert_true(root.key_down(KeyEvent(key=KeyEscape)))
//   assert_true(open.get())
// }

///|
// test "keyboard scope excludes later unrelated focus-taking overlays" {
//   let open = @reactive.signal(true)
//   let other = @reactive.signal(true)
//   let value = @reactive.signal("")
//   let root = @fixture.mount(
//     fn() {
//       @elements.column([
//         policy_overlay(
//           open,
//           @foundation.OverlayBehavior(focus=Contain, escape=Dismiss),
//           fn() { @legacy.text_input(value~) },
//         ),
//         popup(@controls.button("other").build(), open=other, fn(_close) {
//           @controls.button("entry").build()
//         }),
//       ])
//     },
//     text_layout_system=policy_text_system(),
//   )
//   defer root.dispose()
//   assert_true(root.text_input("a"))
//   assert_true(root.key_down(KeyEvent(key=KeyTab)))
//   assert_true(root.text_input("b"))
//   assert_eq(value.get(), "ab")
//   assert_true(root.key_down(KeyEvent(key=KeyEscape)))
//   assert_false(open.get())
//   assert_true(other.get())
// }

///|
test "ignored dismissal events continue to a lower layer" {
  for escape in [false, true] {
    let lower = @reactive.signal(true)
    let upper = @reactive.signal(true)
    let root = @fixture.mount(
      fn() {
        @fixture.column([
          policy_overlay(
            lower,
            @foundation.OverlayBehavior(escape=Dismiss, outside_press=Dismiss),
            fn() { empty() },
          ),
          policy_overlay(upper, @foundation.OverlayBehavior(), fn() { empty() }),
        ])
      },
      text_layout_system=policy_text_system(),
    )
    defer root.dispose()
    if escape {
      assert_true(root.key_down(KeyEvent(key=KeyEscape)))
    } else {
      assert_true(
        root.click_at(
          size=Size(width=320.0, height=240.0),
          point=Point(x=300.0, y=200.0),
        ),
      )
    }
    assert_true(upper.get())
    assert_false(lower.get())
  }
}
