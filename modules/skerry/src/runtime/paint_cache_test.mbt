///|
fn paint_probe(
  calls : Ref[Int32],
  color~ : () -> @foundation.Color = @foundation.Color::white,
  reactivity~ : @view.Reactivity = @view.Reactivity(),
  style~ : @style.BoxStyle = @style.BoxStyle().height(30.0),
  events~ : @view.ElementEvents = @view.ElementEvents(),
) -> @view.View {
  @view.element(
    style~,
    events~,
    reactivity~,
    painter=@view.Painter(fn(context, frame) {
      calls.val += 1
      context.renderer.fill_rect(frame, color())
    }),
  )
}

///|
test "local paint changes reuse neighbors while explicit root paints sample manual state" {
  let a = Ref(0)
  let b = Ref(0)
  let value = @reactive.signal(false)
  let manual = Ref(@foundation.Color::white())
  let root = @fixture.mount(
    () => {
      @fixture.column([
        paint_probe(
          a,
          color=() => {
            if value.get() {
              @foundation.Color::black()
            } else {
              @foundation.Color::white()
            }
          },
          reactivity=@view.Reactivity::paint(() => ignore(value.get())),
        ),
        paint_probe(b, color=() => manual.val),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=100.0)
  ignore(root.record_scene(size~))
  assert_eq((a.val, b.val), (1, 1))
  value.set(true)
  let changed = root.record_scene(size~)
  assert_eq((a.val, b.val), (2, 1))
  let before = root.frame_stats()
  manual.val = @foundation.Color::black()
  root.mark_paint_dirty()
  let forced = root.record_scene(size~)
  assert_eq((a.val, b.val), (3, 2))
  assert_eq(
    forced.damage(changed),
    Some(@foundation.Rect(x=0.0, y=30.0, width=120.0, height=30.0)),
  )
  assert_eq(root.frame_stats().layout_count, before.layout_count)
  // An explicit recording on a clean root also samples external manual state.
  manual.val = @foundation.Color::white()
  ignore(root.record_scene(size~))
  assert_eq((a.val, b.val), (4, 3))
  root.paint(StyleRecorder(), size~)
  assert_eq((a.val, b.val), (5, 4))
  manual.val = @foundation.Color::black()
  ignore(root.after_present(fn() { () }))
  ignore(root.record_scene(size~))
  assert_eq((a.val, b.val), (6, 5))
}

///|
// test "caret ticks and text edits reuse the painters outside the input" {
//   let now = Ref(0.0)
//   let before = Ref(0)
//   let after = Ref(0)
//   let value = @reactive.signal("abc")
//   let root = @fixture.mount(
//     () => {
//       @elements.column([
//         paint_probe(before),
//         @legacy.text_input(value~),
//         paint_probe(after),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//     clock=() => now.val,
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=200.0, height=150.0)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   let visible = root.record_scene(size~)
//   let stats = root.frame_stats()
//   for time in [500.0, 1000.0, 1500.0] {
//     now.val = time
//     root.drain_actions()
//     let scene = root.record_scene(size~)
//     assert_eq((before.val, after.val), (1, 1))
//     assert_eq(root.frame_stats().layout_count, stats.layout_count)
//     assert_eq(root.frame_stats().text_measure_count, stats.text_measure_count)
//     if time == 1000.0 {
//       assert_eq(scene.damage(visible), None)
//     }
//   }
//   assert_true(root.text_input("!"))
//   ignore(root.record_scene(size~))
//   assert_eq(value.peek(), "abc!")
//   assert_eq((before.val, after.val), (1, 1))
// }

///|
test "parent paint invalidation refreshes its subtree without repainting a sibling" {
  let a = Ref(0)
  let b = Ref(0)
  let color = Ref(@foundation.Color::white())
  let active = @reactive.signal(false)
  let root = @fixture.mount(
    () => {
      @fixture.column([
        @fixture.column(
          [paint_probe(a, color=() => color.val)],
          style=@fixture.FlexStyle::computed(() => {
            @fixture.FlexStyle().surface(
              @style.BoxStyle().background(
                if active.get() {
                  @foundation.Color::black()
                } else {
                  @foundation.Color::white()
                },
              ),
            )
          }),
        ),
        paint_probe(b),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=100.0)
  ignore(root.record_scene(size~))
  color.val = @foundation.Color::black()
  active.set(true)
  ignore(root.record_scene(size~))
  assert_eq((a.val, b.val), (2, 1))
}

///|
test "hover focus and disabled context repaint only affected painters" {
  let a = Ref(0)
  let b = Ref(0)
  let c = Ref(0)
  let disabled = @reactive.signal(false)
  let root = @fixture.mount(
    () => {
      @fixture.column([
        paint_probe(a, events=@view.ElementEvents(focusable=true)),
        paint_probe(b, events=@view.ElementEvents(focusable=true, disabled~)),
        paint_probe(c),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=120.0)
  ignore(root.record_scene(size~))
  ignore(root.pointer_move(size~, point=@foundation.Point(x=10.0, y=10.0)))
  ignore(root.record_scene(size~))
  assert_eq((a.val, b.val, c.val), (2, 1, 1))
  ignore(root.pointer_move(size~, point=@foundation.Point(x=10.0, y=40.0)))
  ignore(root.record_scene(size~))
  assert_eq((a.val, b.val, c.val), (3, 2, 1))
  assert_true(root.key_down(test_key_event(KeyTab)))
  ignore(root.record_scene(size~))
  assert_eq((a.val, b.val, c.val), (4, 2, 1))
  disabled.set(true)
  ignore(root.record_scene(size~))
  assert_eq((a.val, b.val, c.val), (4, 3, 1))
  root.set_theme(@style.Theme(palette=@style.Palette::dark()))
  ignore(root.record_scene(size~))
  assert_eq((a.val, b.val, c.val), (5, 4, 2))
  ignore(root.record_scene(size=@foundation.Size(width=150.0, height=120.0)))
  assert_eq((a.val, b.val, c.val), (6, 5, 3))
}

///|
test "local and global invalidation during a painter survive into the next frame" {
  for global in [false, true] {
    let neighbor = Ref(0)
    let paints = Ref(0)
    let change = Ref(false)
    let value = @reactive.signal(0)
    let root_ref : Ref[@runtime.UiRoot?] = Ref(None)
    let root = @fixture.mount(
      () => {
        @fixture.column([
          paint_probe(neighbor),
          @view.element(
            style=@style.BoxStyle().height(30.0),
            reactivity=@view.Reactivity::paint(() => ignore(value.get())),
            painter=@view.Painter(fn(context, frame) {
              paints.val += 1
              context.renderer.fill_rect(
                frame,
                if value.get() == 1 {
                  @foundation.Color::black()
                } else {
                  @foundation.Color::white()
                },
              )
              if change.val {
                change.val = false
                value.set(2)
                if global {
                  root_ref.val.unwrap().mark_paint_dirty()
                }
              }
            }),
          ),
        ])
      },
      text_layout_system=test_text_layout_system(),
    )
    defer root.dispose()
    root_ref.val = Some(root)
    let size = @foundation.Size(width=120.0, height=100.0)
    let initial = root.record_scene(size~)
    change.val = true
    value.set(1)
    ignore(root.record_scene(size~))
    assert_true(root.needs_frame())
    assert_eq((paints.val, neighbor.val), (2, 1))
    let settled = root.record_scene(size~)
    assert_false(root.needs_frame())
    assert_eq(paints.val, 3)
    assert_eq(neighbor.val, if global { 2 } else { 1 })
    assert_eq(settled.damage(initial), None)
  }
}

///|
test "scrolling and keyed replacement update geometry and do not call removed painters" {
  let counts = Map::from_array([(1, Ref(0)), (2, Ref(0)), (3, Ref(0))])
  let items = @reactive.signal([1, 2, 3])
  let offset = @reactive.signal(0.0)
  let stable = Ref(0)
  let root = @fixture.mount(
    () => {
      @fixture.column([
        @fixture.scroll_view(
          @fixture.for_each(() => items.get(), id => id, get => {
            paint_probe(counts[get()])
          }).build(),
          offset~,
          style=@style.BoxStyle().height(45.0),
        ),
        paint_probe(stable),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=100.0)
  ignore(root.record_scene(size~))
  offset.set(20.0)
  ignore(root.record_scene(size~))
  assert_eq(stable.val, 1)
  assert_eq(counts[1].val, 2)
  items.set([2, 3])
  ignore(root.record_scene(size~))
  assert_eq(counts[1].val, 2)
  assert_eq(stable.val, 1)
  items.set([3, 2])
  ignore(root.record_scene(size~))
  assert_eq(counts[1].val, 2)
  assert_eq(stable.val, 1)
  root.dispose()
  offset.set(0.0)
  items.set([1])
  ignore(root.record_scene(size~))
  assert_eq(counts[1].val, 2)
}

///|
test "low level hosts can forward the source ID for selective recording" {
  let calls = Ref(0)
  let neighbor = Ref(0)
  let value = @reactive.signal(false)
  let view = @fixture.column([
    paint_probe(
      calls,
      reactivity=@view.Reactivity::paint(() => ignore(value.get())),
    ),
    paint_probe(neighbor),
  ])
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  let sources : Array[Int32] = []
  let stop = view.mount_reactivity(
    mark_layout_dirty=() => state.invalidate(),
    mark_paint_dirty=() => state.invalidate_paint(),
    on_paint_change=fn(id) {
      sources.push(id)
      state.invalidate_paint(node_id=id)
    },
  )
  defer stop()
  let size = @foundation.Size(width=120.0, height=100.0)
  ignore(state.record_scene(view, size~, focused_path=None))
  value.set(true)
  assert_eq(sources, [view.node_id_at_path([0]).unwrap()])
  ignore(state.record_scene(view, size~, focused_path=None))
  assert_eq((calls.val, neighbor.val), (2, 1))
  state.invalidate_node(view, -1)
  ignore(state.record_scene(view, size~, focused_path=None))
  assert_eq((calls.val, neighbor.val), (3, 2))
  stop()
  value.set(false)
  ignore(state.record_scene(view, size~, focused_path=None))
  assert_eq((calls.val, neighbor.val), (4, 3))
  ignore(state.record_scene(view, size~, focused_path=None))
  assert_eq((calls.val, neighbor.val), (5, 4))
}

///|
test "disposal during recording cancels the frame and subsequent painter work" {
  let paints = Ref(0)
  let value = @reactive.signal(false)
  let root_ref : Ref[@runtime.UiRoot?] = Ref(None)
  let root = @fixture.mount(
    () => {
      @view.element(
        style=@style.BoxStyle(),
        reactivity=@view.Reactivity::paint(() => ignore(value.get())),
        painter=@view.Painter(fn(context, frame) {
          paints.val += 1
          context.renderer.fill_rect(frame, @foundation.Color::white())
          if value.get() {
            root_ref.val.unwrap().dispose()
          }
        }),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  root_ref.val = Some(root)
  let size = @foundation.Size(width=120.0, height=100.0)
  ignore(root.record_scene(size~))
  value.set(true)
  ignore(root.record_scene(size~))
  assert_true(root.is_disposed())
  assert_false(root.needs_frame())
  assert_eq(paints.val, 2)
  let empty = root.record_scene(size~)
  assert_eq(empty.images.length(), 0)
  assert_eq(paints.val, 2)
}

///|
// test "dialog typing and blinking reuse background and preserve ancestor invalidation" {
//   let background = Ref(0)
//   let heading = Ref(0)
//   let now = Ref(0.0)
//   let open = @reactive.signal(true)
//   let value = @reactive.signal("abc")
//   let active = @reactive.signal(false)
//   let color = Ref(@foundation.Color::white())
//   let root = @fixture.mount(
//     () => {
//       @elements.column([
//         paint_probe(background),
//         @elements.column(
//           [
//             @legacy.dialog(
//               @controls.button("Open").build(),
//               open~,
//               trigger=Manual,
//               fn(_) {
//                 @elements.column([
//                   paint_probe(heading, color=() => color.val),
//                   @legacy.text_input(value~),
//                 ])
//               },
//             ),
//           ],
//           style=@elements.FlexStyle::computed(() => {
//             @elements.FlexStyle().surface(
//               @style.BoxStyle().background(
//                 if active.get() {
//                   @foundation.Color::black()
//                 } else {
//                   @foundation.Color::white()
//                 },
//               ),
//             )
//           }),
//         ),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//     clock=() => now.val,
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=640.0, height=480.0)
//   ignore(root.record_scene(size~))
//   assert_eq((background.val, heading.val), (1, 1))
//   for _ in 0..<5 {
//     assert_true(root.text_input("x"))
//     ignore(root.record_scene(size~))
//     assert_eq((background.val, heading.val), (1, 1))
//   }
//   color.val = @foundation.Color::black()
//   active.set(true)
//   ignore(root.record_scene(size~))
//   assert_eq((background.val, heading.val), (1, 2))
//   now.val = 500.0
//   root.drain_actions()
//   ignore(root.record_scene(size~))
//   assert_eq((background.val, heading.val), (1, 2))
//   open.set(false)
//   ignore(root.record_scene(size~))
//   assert_eq((background.val, heading.val), (1, 2))
//   open.set(true)
//   ignore(root.record_scene(size~))
//   assert_eq((background.val, heading.val), (1, 3))
// }

///|
test "removing an overlay during paint does not call its disposed painter" {
  let pulse = @reactive.signal(false)
  let a = @reactive.signal(true)
  let b = @reactive.signal(true)
  let first = Ref(0)
  let second = Ref(0)
  let popup = fn(open, other : @reactive.Signal[Bool], calls : Ref[Int32]) {
    @view.popup(
      @controls.button("Anchor").build(),
      open~,
      trigger=Manual,
      focus=false,
      fn(_) {
        @view.element(
          style=@style.BoxStyle().height(30.0),
          reactivity=@view.Reactivity::paint(() => ignore(pulse.get())),
          painter=@view.Painter(fn(context, frame) {
            calls.val += 1
            context.renderer.fill_rect(frame, @foundation.Color::white())
            if pulse.get() {
              other.set(false)
            }
          }),
        )
      },
    )
  }
  let root = @fixture.mount(
    () => @fixture.column([popup(a, b, first), popup(b, a, second)]),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=320.0, height=240.0)
  ignore(root.record_scene(size~))
  assert_eq(first.val + second.val, 2)
  pulse.set(true)
  ignore(root.record_scene(size~))
  assert_eq(first.val + second.val, 3)
  assert_true(root.needs_frame())
  ignore(root.record_scene(size~))
  assert_eq(first.val + second.val, 3)
  assert_false(root.needs_frame())
}

///|
test "full invalidation during initial measurement still records floating content" {
  let first = Ref(true)
  let paints = Ref(0)
  let owner : Ref[@runtime.UiRoot?] = Ref(None)
  let root = @fixture.mount(
    () => {
      @view.popup(
        @controls.button("Open").build(),
        open=@reactive.signal(true),
        trigger=Manual,
        focus=false,
        fn(_) { paint_probe(paints) },
      )
    },
    text_layout_system=test_text_layout_system(on_measure=fn() {
      if first.val && owner.val is Some(root) {
        first.val = false
        root.mark_paint_dirty()
      }
    }),
  )
  owner.val = Some(root)
  defer root.dispose()
  let size = @foundation.Size(width=200.0, height=150.0)
  let initial = root.record_scene(size~)
  assert_eq(paints.val, 1)
  assert_true(root.needs_frame())
  let settled = root.record_scene(size~)
  assert_eq(paints.val, 2)
  assert_eq(settled.damage(initial), None)
  assert_false(root.needs_frame())
}
