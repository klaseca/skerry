///|
// test "caret ticks hover and focus reuse geometry while resize replaces it" {
//   let now = Ref(0.0)
//   let root = @fixture.mount(
//     () => {
//       @elements.column([@legacy.text_input(), @controls.button("Next").build()])
//     },
//     text_layout_system=test_text_layout_system(),
//     clock=() => now.val,
//   )
//   defer root.dispose()
//   let size = @foundation.Size(width=200.0, height=120.0)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   ignore(root.record_scene(size~))
//   let first = root.snapshot().unwrap()
//   for time in [500.0, 1000.0, 1500.0] {
//     now.val = time
//     root.drain_actions()
//     ignore(root.record_scene(size~))
//     let next = root.snapshot().unwrap()
//     // Frozen frames are shared only when the projection itself is reused.
//     for index, node in next.tree.nodes {
//       assert_true(physical_equal(node.frame, first.tree.nodes[index].frame))
//     }
//     assert_eq(next.frame.layout_count, first.frame.layout_count)
//   }
//   ignore(root.pointer_move(size~, point=Point(x=5.0, y=5.0)))
//   ignore(root.record_scene(size~))
//   assert_true(
//     physical_equal(
//       root.snapshot().unwrap().tree.nodes[0].frame,
//       first.tree.nodes[0].frame,
//     ),
//   )
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   ignore(root.record_scene(size~))
//   assert_true(
//     physical_equal(
//       root.snapshot().unwrap().tree.nodes[0].frame,
//       first.tree.nodes[0].frame,
//     ),
//   )
//   ignore(root.record_scene(size=Size(width=240.0, height=120.0)))
//   let resized = root.snapshot().unwrap()
//   assert_eq(resized.tree.nodes[0].frame.size.width, 240.0)
//   assert_false(
//     physical_equal(resized.tree.nodes[0].frame, first.tree.nodes[0].frame),
//   )
//   assert_eq(first.tree.nodes[0].frame.size.width, 200.0)
// }

///|
test "cached geometry follows scrolling before paint and preserves frozen snapshots" {
  let offset = @reactive.signal(0.0)
  let clicks : Array[Int32] = []
  let root = @fixture.mount(
    () => {
      @fixture.scroll_view(
        @fixture.column([
          scroll_tile(1, clicks),
          scroll_tile(2, clicks),
          scroll_tile(3, clicks),
        ]),
        offset~,
        scrollbar=false,
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=60.0, height=50.0)
  ignore(root.record_scene(size~))
  let before = root.snapshot().unwrap()
  offset.set(40.0)
  // Input must use the new projection even though the next frame is pending.
  assert_true(root.click_at(size~, point=Point(x=5.0, y=25.0)))
  assert_eq(clicks, [3])
  ignore(root.record_scene(size~))
  let after = root.snapshot().unwrap()
  assert_eq(after.tree.nodes[0].scroll.unwrap().offset, 40.0)
  assert_eq(after.tree.nodes[4].frame.origin.y, 20.0)
  assert_eq(after.frame.layout_count, before.frame.layout_count)
  assert_eq(before.tree.nodes[0].scroll.unwrap().offset, 0.0)
  assert_eq(before.tree.nodes[4].frame.origin.y, 60.0)
}

///|
test "style disabled and theme updates refresh cached projection without relayout" {
  let color = @reactive.signal(@foundation.Color::white())
  let disabled = @reactive.signal(false)
  let clicks = Ref(0)
  let root = @fixture.mount(
    () => {
      @view.interactive(
        @fixture.box(
          style=@style.BoxStyle::computed(() => {
            @style.BoxStyle().background(color.get())
          }),
        ),
        disabled~,
        on_click=() => clicks.val += 1,
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=100.0, height=80.0)
  let initial = root.record_scene(size~)
  let before = root.snapshot().unwrap()
  color.set(@foundation.Color::black())
  let changed = root.record_scene(size~)
  assert_true(changed.damage(initial) is Some(_))
  disabled.set(true)
  assert_false(root.click_at(size~, point=Point(x=5.0, y=5.0)))
  ignore(root.record_scene(size~))
  assert_true(root.snapshot().unwrap().tree.nodes[0].disabled)
  assert_false(before.tree.nodes[0].disabled)
  assert_eq(clicks.val, 0)
  disabled.set(false)
  root.set_theme(@style.Theme(palette=@style.Palette::dark()))
  assert_true(root.click_at(size~, point=Point(x=5.0, y=5.0)))
  ignore(root.record_scene(size~))
  let after = root.snapshot().unwrap()
  assert_false(after.tree.nodes[0].disabled)
  assert_eq(
    after.tree.nodes[0].theme,
    @style.Theme(palette=@style.Palette::dark()),
  )
  assert_eq(after.frame.layout_count, before.frame.layout_count)
  assert_eq(clicks.val, 1)
}

///|
test "scroll changes inside a painter cannot publish the previous projection" {
  let offset = @reactive.signal(0.0)
  let change = @reactive.signal(false)
  let first = Ref(true)
  let root = @fixture.mount(
    () => {
      @fixture.scroll_view(
        @fixture.column([
          @view.element(
            style=@style.BoxStyle().height(80.0),
            reactivity=@view.Reactivity::paint(() => ignore(change.get())),
            painter=@view.Painter(fn(context, frame) {
              context.renderer.fill_rect(frame, @foundation.Color::white())
              if change.get() && first.val {
                first.val = false
                offset.set(20.0)
              }
            }),
          ),
        ]),
        offset~,
        scrollbar=false,
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=100.0, height=40.0)
  ignore(root.record_scene(size~))
  change.set(true)
  ignore(root.record_scene(size~))
  assert_true(root.needs_frame())
  assert_true(root.snapshot() is None)
  ignore(root.record_scene(size~))
  let snapshot = root.snapshot().unwrap()
  assert_eq(snapshot.tree.nodes[0].scroll.unwrap().offset, 20.0)
  assert_eq(snapshot.tree.nodes[2].frame.origin.y, -20.0)
}

///|
test "custom hosts share current geometry between recording and input" {
  let pulse = @reactive.signal(false)
  let offset = @reactive.signal(0.0)
  let view = @fixture.scroll_view(
    @view.element(
      style=@style.BoxStyle().height(80.0),
      events=@view.ElementEvents(hit_testable=true),
      reactivity=@view.Reactivity::paint(() => ignore(pulse.get())),
      painter=@view.Painter(fn(context, frame) {
        context.renderer.fill_rect(frame, @foundation.Color::white())
      }),
    ),
    offset~,
    scrollbar=false,
  )
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  let stop = view.mount_reactivity(
    mark_layout_dirty=() => state.invalidate(),
    mark_paint_dirty=() => state.invalidate_paint(),
    on_paint_change=id => state.invalidate_paint(node_id=id),
  )
  defer stop()
  let size = @foundation.Size(width=100.0, height=40.0)
  ignore(state.record_scene(view, size~, focused_path=None))
  let first = state.snapshot(view).unwrap()
  pulse.set(true)
  ignore(state.record_scene(view, size~, focused_path=None))
  ignore(state.hit_test(view, size~, point=Point(x=5.0, y=5.0)))
  assert_true(
    physical_equal(
      state.snapshot(view).unwrap().nodes[0].frame,
      first.nodes[0].frame,
    ),
  )
  offset.set(20.0)
  let hit = state.hit_test(view, size~, point=Point(x=5.0, y=5.0)).unwrap()
  assert_eq(hit.node_id, view.node_id_at_path([0]).unwrap())
  assert_true(state.snapshot(view) is None)
  ignore(state.record_scene(view, size~, focused_path=None))
  let next = state.snapshot(view).unwrap()
  assert_eq(next.nodes[0].scroll.unwrap().offset, 20.0)
  assert_eq(next.nodes[1].frame.origin.y, -20.0)
  state.dispose()
  assert_true(state.snapshot(view) is None)
}

///|
test "scoped themes and overlay sessions refresh the shared projection" {
  let dark = @reactive.signal(false)
  let open = @reactive.signal(true)
  let pulse = @reactive.signal(false)
  let clicks = Ref(0)
  let root = @runtime.mount(
    () => {
      @fixture.style_scope(
        light_theme=@reactive.bind(() => {
          @style.Theme(
            palette=if dark.get() {
              @style.Palette::dark()
            } else {
              @style.Palette()
            },
          )
        }),
        inherit_styles=false,
        () => {
          @view.popup(
            popup_test_button("Open"),
            open~,
            trigger=Manual,
            focus=false,
            fn(_) {
              @view.interactive(
                @view.element(
                  component_name="CachePopupSurface",
                  style=@style.BoxStyle().width(100.0).height(30.0),
                  reactivity=@view.Reactivity::paint(() => ignore(pulse.get())),
                  painter=@view.Painter(fn(context, frame) {
                    context.renderer.fill_rect(
                      frame,
                      @foundation.Color::white(),
                    )
                  }),
                ),
                on_click=() => clicks.val += 1,
              )
            },
          )
        },
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=200.0, height=150.0)
  ignore(root.record_scene(size~))
  let first = root.snapshot().unwrap()
  let surface = first.tree.nodes.last().unwrap()
  pulse.set(true)
  ignore(root.record_scene(size~))
  assert_true(
    physical_equal(
      root.snapshot().unwrap().tree.nodes.last().unwrap().frame,
      surface.frame,
    ),
  )
  dark.set(true)
  ignore(root.record_scene(size~))
  let themed = root.snapshot().unwrap()
  assert_eq(
    themed.tree.nodes.last().unwrap().theme,
    @style.Theme(palette=@style.Palette::dark()),
  )
  assert_eq(themed.frame.layout_count, first.frame.layout_count)
  open.set(false)
  ignore(root.record_scene(size~))
  assert_false(
    root.snapshot().unwrap().tree.nodes.any(node => {
      node.component_name == "CachePopupSurface"
    }),
  )
  open.set(true)
  ignore(root.record_scene(size~))
  let reopened = root.snapshot().unwrap().tree.nodes.last().unwrap()
  assert_eq(reopened.component_name, "CachePopupSurface")
  assert_true(reopened.id != surface.id)
  assert_true(
    root.click_at(
      size~,
      point=Point(
        x=reopened.frame.origin.x + 5.0,
        y=reopened.frame.origin.y + 5.0,
      ),
    ),
  )
  assert_eq(clicks.val, 1)
}
