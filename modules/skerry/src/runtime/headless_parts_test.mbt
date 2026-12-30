///|
priv struct ProbeChild(() -> @view.View)

///|
impl @view.Content for ProbeChild with fn build(self) {
  (self.0)()
}

///|
test "reusing a headless checkbox builder keeps local state per build" {
  let changes : Array[Bool] = []
  let checkbox = @headless.Checkbox::root()
    .child(@typed.text("Mail"))
    .on_change(event => changes.push(event.value))
  let root = @runtime.mount(
    fn() { @typed.column().children([checkbox, checkbox]) },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  for _ in 0..<2 {
    assert_true(root.key_down(test_key_event(KeyTab)))
    assert_true(root.key_down(test_key_event(KeySpace)))
  }
  assert_true(root.key_down(test_key_event(KeySpace)))
  assert_eq(changes, [true, true, false])
}

///|
test "a decorative text indicator leaves the checkbox label unambiguous" {
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root().children([
        @headless.Checkbox::indicator().render(_ => @typed.text("X")),
        @typed.text("Mail"),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=140.0, height=60.0)))
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Checkbox(name="Mail", checked=false)),
  )
}

///|
test "a decorative text indicator alone cannot name the checkbox" {
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root().child(
        ProbeChild(fn() {
          @typed.text("X").build().selection_indicator(Checkbox)
        }),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=140.0, height=60.0)))
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Checkbox(name="", checked=false)),
  )
}

///|
test "a disabled wrapper blocks clicks on the indicator and its label" {
  let checked = @reactive.signal(false)
  let blocked = @reactive.signal(true)
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root()
      .checked(checked)
      .child(
        @typed.row()
        .disabled(blocked)
        .children([
          @headless.Checkbox::indicator().style(
            @style.FlexStyle().width(18.0).height(18.0),
          ),
          @typed.text("Mail"),
        ]),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=60.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  let mark = nodes[2].frame.origin
  let label = nodes[3].frame.origin
  let point = @foundation.Point(x=mark.x + 5.0, y=mark.y + 5.0)
  assert_false(
    root.click_at(size~, point=Point(x=label.x + 5.0, y=label.y + 5.0)),
  )
  assert_false(root.click_at(size~, point~))
  assert_false(checked.get())
  blocked.set(false)
  assert_true(root.click_at(size~, point~))
  assert_true(checked.get())
}

///|
test "a translated indicator shares hover, capture and activation with its owner" {
  let checked = @reactive.signal(false)
  let disabled = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @typed.column()
      .style(@style.FlexStyle().align_items(Start))
      .child(
        @headless.Checkbox::root()
        .checked(checked)
        .disabled(disabled)
        .child(
          @typed.row().child(
            @headless.Checkbox::indicator()
            .style(@style.FlexStyle().width(20.0).height(20.0))
            .translated(Point(x=30.0, y=0.0)),
          ),
        ),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=60.0)
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  let p = nodes[3].frame.origin
  let point = @foundation.Point(x=p.x + 5.0, y=p.y + 5.0)
  assert_false(nodes[1].frame.contains(point))
  assert_true(root.pointer_down(size~, point~))
  ignore(root.record_scene(size~))
  let pressed = root.snapshot().unwrap().tree.nodes
  assert_true(
    pressed[1].state.hovered &&
    pressed[1].state.pressed &&
    pressed[1].state.focused,
  )
  assert_true(pressed[3].state.hovered && pressed[3].state.pressed)
  assert_false(pressed[3].state.focused || pressed[3].focusable)
  assert_true(root.pointer_up(size~, point~))
  assert_true(checked.get())
  assert_true(root.click_at(size~, point~))
  assert_false(checked.get())
  disabled.set(true)
  assert_false(root.click_at(size~, point~))
  assert_false(checked.get())
}

///|
test "a decorative subtree never promotes a popup to an overlay" {
  let checked = @reactive.signal(false)
  let open = @reactive.signal(true)
  let draws = Ref(0)
  let view = @headless.Checkbox::root()
    .checked(checked)
    .child(
      @headless.Checkbox::indicator().child(
        ProbeChild(fn() {
          @view.popup(
            @typed.text("x").build(),
            open~,
            trigger=Manual,
            focus=false,
            fn(_) {
              @view.element(
                style=@style.BoxStyle().width(16.0).height(16.0),
                painter=@view.Painter(fn(_, _) { draws.val += 1 }),
              )
            },
          )
        }),
      ),
    )
    .build()
  let root = @fixture.mount(
    fn() { view },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=180.0, height=100.0)
  for selected in [false, true] {
    checked.set(selected)
    ignore(root.record_scene(size~))
    assert_true(view.overlay_targets().is_empty())
    assert_eq(draws.val, 0)
    root.paint(StyleRecorder(), size~)
    assert_eq(draws.val, 0)
    assert_false(root.key_down(test_key_event(KeyEscape)))
    assert_true(open.get())
  }
}

///|
test "a decorative subtree contributes no tab stops or direct input targets" {
  let view = @headless.Checkbox::root()
    .child(
      @headless.Checkbox::indicator().child(
        @headless.Button::root().child(@typed.text("X")),
      ),
    )
    .build()
  assert_eq(view.focusable_paths(), [[]])
  assert_eq(view.tab_focus_paths(), [[]])
  assert_false(view.focus_path([0, 0]))
}

///|
test "accessible names update without changing roles, focus or paint" {
  let name = @reactive.signal("Group")
  let root = @runtime.mount(
    fn() {
      @typed.row()
      .accessible_name(name)
      .child(
        @headless.Checkbox::root()
        .accessible_name("Notifications")
        .child(@typed.text("Mail")),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=100.0, height=40.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[0].semantics, Some(Named(name="Group")))
  assert_false(nodes[0].focusable)
  assert_eq(
    nodes[1].semantics,
    Some(Checkbox(name="Notifications", checked=false)),
  )
  name.set("Updated")
  assert_eq(root.dirty(), Clean)
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Named(name="Updated")),
  )
}

///|
test "a static checkbox with no selection painter updates semantics without repaint" {
  let checked = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root().checked(checked).child(@typed.text("Mail"))
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=100.0, height=40.0)))
  checked.set(true)
  assert_eq(root.dirty(), Clean)
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Checkbox(name="Mail", checked=true)),
  )
}

///|
test "a decorative mark never intercepts the checkbox even when hidden or disabled" {
  let checked = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root()
      .checked(checked)
      .child(
        @headless.Checkbox::indicator()
        .style(@style.FlexStyle().width(24.0).height(24.0))
        .child(
          @typed.box()
          .style(@style.BoxStyle().width(16.0).height(16.0))
          .disabled(true),
        ),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=40.0)
  for expected in [true, false] {
    ignore(root.record_scene(size~))
    let mark = root.snapshot().unwrap().tree.nodes[2].frame.origin
    assert_true(
      root.click_at(size~, point=Point(x=mark.x + 5.0, y=mark.y + 5.0)),
    )
    assert_eq(checked.get(), expected)
  }
}

///|
test "focus moves between the row and a dynamic clipped part without changing owner" {
  let checked = @reactive.signal(false)
  let shown = @reactive.signal(false)
  let disabled = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root()
      .checked(checked)
      .children([
        @view.show(fn() { shown.get() }, fn() {
          @headless.Checkbox::indicator()
          .style(@style.FlexStyle().width(20.0).height(20.0).radius(6.0))
          .disabled(disabled)
          .clip()
        }),
        @typed.text("Mail"),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=60.0)
  assert_true(root.key_down(test_key_event(KeyTab)))
  for
    (visible, blocked) in [
      (false, false),
      (true, false),
      (true, true),
      (true, false),
      (false, false),
    ] {
    shown.set(visible)
    disabled.set(blocked)
    ignore(root.record_scene(size~))
    let nodes = root.snapshot().unwrap().tree.nodes
    assert_true(nodes[0].state.focused)
    assert_eq(nodes[0].state.focus_visible, !visible || blocked)
    if visible {
      assert_eq(nodes[2].state.focus_visible, !blocked)
      if !blocked {
        assert_eq(nodes[2].computed_style.unwrap().outline_offset, Some(-2.0))
        let recorder = StyleRecorder()
        root.paint(recorder, size~)
        assert_eq(recorder.strokes.length(), 1)
        assert_eq(recorder.strokes[0].2, 5.0)
      }
    }
  }
}

///|
fn mount_scrollable_radio(offset : @reactive.Signal[Double]) -> @runtime.UiRoot {
  let selected = @reactive.signal(false)
  @runtime.mount(
    fn() {
      @headless.Radio::root()
      .selected(selected)
      .child(
        @typed.scroll_view(
          @typed.column().children([
            @headless.Radio::indicator().style(
              @style.FlexStyle().width(18.0).height(18.0).shrink(0.0),
            ),
            @typed.box().style(@style.BoxStyle().height(80.0).shrink(0.0)),
          ]),
        )
        .offset(offset)
        .style(@style.BoxStyle().height(32.0).width(60.0)),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
}

///|
test "the wheel over a radio indicator reaches the nested scroll view" {
  let offset = @reactive.signal(0.0)
  let root = mount_scrollable_radio(offset)
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=60.0)
  ignore(root.record_scene(size~))
  let mark = root.snapshot().unwrap().tree.nodes[3].frame.origin
  let point = @foundation.Point(x=mark.x + 5.0, y=mark.y + 5.0)
  assert_true(root.scroll_at(size~, point~, delta=Point(x=0.0, y=10.0)))
  assert_eq(offset.get(), 10.0)
}

///|
test "scrolling a focus part out of view restores the owner's ring" {
  let offset = @reactive.signal(0.0)
  let root = mount_scrollable_radio(offset)
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=60.0)
  assert_true(root.key_down(test_key_event(KeyTab)))
  for y in [0.0, 40.0, 0.0] {
    offset.set(y)
    ignore(root.record_scene(size~))
    let nodes = root.snapshot().unwrap().tree.nodes
    assert_true(nodes[0].state.focused)
    assert_eq(nodes[0].state.focus_visible, y > 0.0)
    assert_eq(nodes[3].state.focus_visible, y == 0.0)
  }
}

///|
test "pointer and keyboard switch the ring without changing the focus owner" {
  let checked = @reactive.signal(false)
  let color = @foundation.Color::black()
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root()
      .checked(checked)
      .style(@style.FlexStyle().focused(@style.Appearance().background(color)))
      .children([
        @headless.Checkbox::track().style(
          @style.FlexStyle().width(30.0).height(18.0),
        ),
        @typed.text("Mail"),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  let point = @foundation.Point(x=8.0, y=8.0)
  let check = fn(visible : Bool) raise {
    ignore(root.record_scene(size~))
    let nodes = root.snapshot().unwrap().tree.nodes
    assert_true(nodes[0].state.focused)
    assert_eq(nodes[0].computed_style.unwrap().background, Some(color))
    assert_eq(nodes[0].computed_style.unwrap().outline_color, None)
    assert_false(nodes[1].state.focused)
    assert_eq(nodes[1].state.focus_visible, visible)
    assert_eq(
      nodes[1].computed_style.unwrap().outline_color is Some(_),
      visible,
    )
  }
  assert_true(root.click_at(size~, point~))
  check(false)
  ignore(root.key_down(test_key_event(KeyArrowRight)))
  check(true)
  ignore(root.pointer_move(size~, point~))
  check(true)
  assert_true(root.pointer_down(size~, point~))
  check(false)
  assert_true(root.pointer_up(size~, point~))
  check(false)
}

///|
fn feedback_checkbox() -> @headless.Checkbox {
  @headless.Checkbox::root().children([
    @headless.Checkbox::indicator().style(
      @style.FlexStyle()
      .width(18.0)
      .height(18.0)
      .hovered(@style.Appearance().background(@foundation.Color::black()))
      .pressed(@style.Appearance().background(@foundation.Color::white())),
    ),
    @typed.text("Mail"),
  ])
}

///|
test "label hover and pointer cancellation repaint the cached indicator without layout" {
  let root = @runtime.mount(
    feedback_checkbox,
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  let initial = root.record_scene(size~)
  let origin = root.snapshot().unwrap().tree.nodes[2].frame.origin
  let point = @foundation.Point(x=origin.x + 2.0, y=origin.y + 2.0)
  ignore(root.pointer_move(size~, point~))
  let hover = root.record_scene(size~)
  assert_true(initial.damage(hover) is Some(_))
  assert_true(root.pointer_down(size~, point~))
  let press = root.record_scene(size~)
  assert_true(hover.damage(press) is Some(_))
  assert_true(root.pointer_cancel())
  root.pointer_leave()
  assert_eq(initial.damage(root.record_scene(size~)), None)
  assert_eq(root.frame_stats().layout_count, 1)
}

///|
test "space press and release repaint the indicator without layout" {
  let root = @runtime.mount(
    feedback_checkbox,
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  assert_true(root.key_down(test_key_event(KeyTab)))
  let before = root.record_scene(size~)
  assert_true(root.key_down(test_key_event(KeySpace)))
  let pressed = root.record_scene(size~)
  assert_true(before.damage(pressed) is Some(_))
  assert_true(root.snapshot().unwrap().tree.nodes[1].state.pressed)
  assert_true(root.key_up(test_key_event(KeySpace)))
  assert_eq(before.damage(root.record_scene(size~)), None)
  assert_false(root.snapshot().unwrap().tree.nodes[1].state.pressed)
  assert_eq(root.frame_stats().layout_count, 1)
}

///|
test "a stale keyboard press cannot keep an unfocused indicator pressed" {
  let view = feedback_checkbox().build()
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  let id = view.node_id_at_path([]).unwrap()
  let initial = state.record_scene(view, size~, focused_path=None)
  let pressed = state.record_scene(
    view,
    size~,
    focused_path=Some([]),
    show_focus=false,
    keyboard_pressed_node_id=id,
  )
  assert_true(initial.damage(pressed) is Some(_))
  let blurred = state.record_scene(
    view,
    size~,
    focused_path=None,
    keyboard_pressed_node_id=id,
  )
  assert_eq(initial.damage(blurred), None)
  let nodes = state.snapshot(view).unwrap().nodes
  assert_false(nodes[0].state.pressed || nodes[1].state.pressed)
}

///|
test "cached choice indicator follows focus without a second tab stop" {
  let choice = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      let indicator = @headless.Radio::indicator().style(
        @style.FlexStyle().width(18.0).height(18.0),
      )
      @typed.column().children([
        @headless.Radio::root()
        .selected(choice)
        .child(@typed.row().child(indicator))
        .child(@typed.text("A")),
        @headless.Button::root().child(@typed.text("Next")),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=80.0)
  let before = root.record_scene(size~)
  assert_true(root.key_down(test_key_event(KeyTab)))
  let focused = root.record_scene(size~)
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_true(nodes[1].state.focused)
  assert_false(nodes[3].focusable)
  assert_false(nodes[3].state.focused)
  assert_true(nodes[3].computed_style.unwrap().outline_color is Some(_))
  assert_eq(nodes[1].computed_style.unwrap().outline_color, None)
  assert_true(before.damage(focused) is Some(_))
  assert_true(root.key_down(test_key_event(KeyTab)))
  let after = root.record_scene(size~)
  let next = root.snapshot().unwrap()
  assert_eq(next.focused_node_id, Some(nodes[5].id))
  assert_eq(next.tree.nodes[3].computed_style.unwrap().outline_color, None)
  assert_true(
    next.tree.nodes[5].computed_style.unwrap().outline_color is Some(_),
  )
  assert_true(focused.damage(after) is Some(_))
}

///|
test "only the first visible matching part draws the customized focus ring" {
  let checked = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      let frame = @style.FlexStyle().width(18.0).height(18.0)
      let ring = @style.Appearance().outline(@style.accent_token, width=3.0)
      @headless.Checkbox::root()
      .checked(checked)
      .children([
        @headless.Checkbox::indicator().style(@style.FlexStyle().width(0.0)),
        @headless.Checkbox::indicator().style(frame.focus_visible(ring)),
        @headless.Checkbox::indicator().style(frame),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  ignore(root.record_scene(size~))
  assert_true(root.key_down(test_key_event(KeyTab)))
  ignore(root.record_scene(size~))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[0].computed_style.unwrap().outline_color, None)
  assert_eq(nodes[1].computed_style.unwrap().outline_color, None)
  assert_eq(nodes[2].computed_style.unwrap().outline_width, Some(3.0))
  assert_eq(nodes[3].computed_style.unwrap().outline_color, None)
}

///|
test "a headless checkbox without an indicator outlines the row" {
  let checked = @reactive.signal(false)
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root().checked(checked).child(@typed.text("Mail"))
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  let before = root.record_scene(size~)
  assert_true(root.key_down(test_key_event(KeyTab)))
  let after = root.record_scene(size~)
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_true(nodes[0].computed_style.unwrap().outline_color is Some(_))
  assert_true(before.damage(after) is Some(_))
}

///|
test "a custom painter reads selection from a headless root through a nested row" {
  let checked = @reactive.signal(false)
  let seen = Ref(true)
  let root = @runtime.mount(
    fn() {
      @headless.Checkbox::root()
      .checked(checked)
      .child(
        @typed.row().child(
          ProbeChild(fn() {
            @view.element(
              style=@style.BoxStyle().width(20.0).height(20.0),
              painter=@view.Painter(fn(context, _) {
                seen.val = context.selected
              }).with_selection(),
            )
          }),
        ),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=40.0)
  ignore(root.record_scene(size~))
  assert_false(seen.val)
  checked.set(true)
  assert_eq(root.dirty(), NeedsPaint)
  ignore(root.record_scene(size~))
  assert_true(seen.val)
}

///|
test "checkbox styles its frame and indicator and keeps the mark mounted" {
  let checked = @reactive.signal(false)
  let label = @reactive.signal("Mail")
  let root = @runtime.mount(
    fn() {
      let mark = @typed.box().style(
        @style.BoxStyle().width(8.0).height(8.0).background(@style.accent_token),
      )
      let indicator = @headless.Checkbox::indicator()
        .style(
          @style.FlexStyle()
          .width(20.0)
          .height(20.0)
          .stroke(@style.border_token),
        )
        .child(mark)
      @headless.Checkbox::root()
      .checked(checked)
      .style(@style.FlexStyle().spacing(6.0))
      .children() <| [
        indicator,
        @typed.text(label),
      ]
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  let off = root.record_scene(size~)
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes.length(), 4)
  assert_eq(nodes[0].semantics, Some(Checkbox(name="Mail", checked=false)))
  assert_eq(nodes[1].frame.size.width, 20.0)
  assert_eq(nodes[3].frame.origin.x, 26.0)
  assert_false(nodes[1].focusable)
  checked.set(true)
  assert_eq(root.dirty(), NeedsPaint)
  let on = root.record_scene(size~)
  assert_true(on.damage(off) is Some(_))
  let after = root.snapshot().unwrap().tree.nodes
  assert_eq(after[2].id, nodes[2].id)
  assert_eq(after[2].frame, nodes[2].frame)
  assert_eq(after[0].semantics, Some(Checkbox(name="Mail", checked=true)))
  checked.set(false)
  assert_eq(off.damage(root.record_scene(size~)), None)
  label.set("Inbox")
  ignore(root.record_scene(size~))
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Checkbox(name="Inbox", checked=false)),
  )
}

///|
test "nested radio indicator responds to keyboard activation" {
  let selected = @reactive.signal(false)
  let radio_draws = Ref(0)
  let other_draws = Ref(0)
  let marker = fn(draws : Ref[Int32]) {
    @view.element(
      style=@style.BoxStyle().width(8.0).height(8.0),
      painter=@view.Painter(fn(_, _) { draws.val += 1 }),
    )
  }
  let root = @runtime.mount(
    fn() {
      @headless.Radio::root()
      .selected(selected)
      .style(@style.FlexStyle().spacing(4.0))
      .child(
        @typed.row().child(
          @headless.Radio::indicator().child(
            ProbeChild(fn() { marker(radio_draws) }),
          ),
        ),
      )
      .child(
        @headless.Checkbox::indicator().child(
          ProbeChild(fn() { marker(other_draws) }),
        ),
      )
      .child(@typed.text("A"))
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  ignore(root.record_scene(size~))
  assert_eq(radio_draws.val, 0)
  assert_true(root.key_down(test_key_event(KeyTab)))
  assert_true(root.key_down(test_key_event(KeySpace)))
  ignore(root.record_scene(size~))
  assert_true(selected.get())
  assert_eq(radio_draws.val, 1)
  assert_eq(other_draws.val, 0)
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].semantics,
    Some(Radio(name="A", selected=true)),
  )
}

///|
test "button factory returns a reusable styled root with its own focus and label" {
  let base = @headless.Button::root().style(@style.FlexStyle().height(32.0))
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        base.child(@typed.text("A")),
        base.child(@typed.text("B")),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=100.0, height=80.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].semantics, Some(Button(name="A", can_activate=false)))
  assert_eq(nodes[3].semantics, Some(Button(name="B", can_activate=false)))
  assert_eq(nodes[1].frame.size.height, 32.0)
  assert_true(nodes[1].focusable)
  assert_false(nodes[2].focusable)
}
