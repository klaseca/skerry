///|
test "style scopes inherit append and isolate typed declarations" {
  let red = @foundation.Color::rgb(r=180, g=40, b=50)
  let green = @foundation.Color::rgb(r=20, g=150, b=50)
  let blue = @foundation.Color::rgb(r=30, g=60, b=180)
  let font = @foundation.FontSpec::default().size(18.0)
  let component = @style.FlexStyle().color(blue)
  let root = @fixture.mount(
    fn() {
      @fixture.column([
        @controls.button("outside").build(),
        (@fixture.style_scope(
          styles=@style.Styles()
            .set(
              @controls.button_token,
              @style.FlexStyle().radius(10.0).background(green),
            )
            .add(
              SimpleCardStyle().surface(
                @fixture.FlexStyle().padding(@foundation.Insets::all(12.0)),
              ),
            ),
        ) <| fn() {
          @fixture.column([
            @controls.button("outer").build(),
            (@fixture.style_scope(
              styles=@style.Styles().set(
                @controls.button_token,
                @style.FlexStyle().height(56.0).radius(14.0),
              ),
            ) <| fn() {
              styled_card([
                @controls.button("inner").build(),
                @controls.button("local")
                .style(@style.FlexStyle().radius(2.0).background(blue))
                .build(),
              ])
            }).build(),
            @controls.button("outer sibling").build(),
          ])
        }).build(),
      ])
    },
    theme=Theme(
      font~,
      palette=@style.Palette::dark(),
      styles=@style.Styles()
        .set(@controls.button_token, component)
        .set(
          @controls.button_token,
          @style.FlexStyle()
          .width(180.0)
          .height(48.0)
          .radius(4.0)
          .hovered(@style.Appearance().background(red)),
        ),
    ),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let renderer = StyleRecorder()
  let size = @foundation.Size(width=400.0, height=600.0)
  root.paint(renderer, size~)
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes.length(), 13)
  for pair in [(1, 4.0), (4, 10.0), (7, 14.0), (9, 2.0), (11, 10.0)] {
    let (index, radius) = pair
    assert_eq(nodes[index].frame.size.width, 180.0)
    assert_eq(nodes[index].computed_style.unwrap().radius, Some(radius))
    assert_eq(nodes[index].theme.font, font)
    assert_eq(
      nodes[index].theme.tokens,
      @style.Theme(palette=@style.Palette::dark()).tokens,
    )
    assert_eq(
      nodes[index].theme.styles.get(token=@controls.button_token)[0],
      component,
    )
  }
  assert_eq(nodes[1].frame.size.height, 48.0)
  assert_eq(nodes[4].frame.size.height, 48.0)
  assert_eq(nodes[7].frame.size.height, 56.0)
  assert_eq(nodes[9].frame.size.height, 56.0)
  assert_eq(nodes[11].frame.size.height, 48.0)
  assert_eq(nodes[6].padding, @foundation.Insets::all(12.0))
  ignore(
    root.pointer_move(
      size~,
      point=Point(
        x=nodes[4].frame.origin.x + 5.0,
        y=nodes[4].frame.origin.y + 5.0,
      ),
    ),
  )
  root.paint(renderer, size~)
  let hovered = root.snapshot().unwrap().tree.nodes[4]
  assert_true(hovered.state.hovered)
  assert_eq(hovered.computed_style.unwrap().background, Some(green))
  assert_eq(nodes[9].computed_style.unwrap().background, Some(blue))
}

///|
test "consecutive style scopes keep one node and settle before synchronous wakeup" {
  let red = @foundation.Color::rgb(r=180, g=40, b=50)
  let green = @foundation.Color::rgb(r=20, g=150, b=50)
  let original_id : Ref[Int32?] = Ref(None)
  let builds = Ref(0)
  let seen : Array[@style.Theme] = []
  let root = @runtime.mount(
    fn() {
      @view.style_scope(
        styles=@style.Styles().set(
          @controls.button_token,
          @style.FlexStyle().radius(10.0),
        ),
      ) <| fn() {
        @fixture.style_scope(
          styles=@style.Styles().set(
            @controls.button_token,
            @style.FlexStyle().padding(@foundation.Insets::all(12.0)),
          ),
        ) <| fn() {
          builds.val += 1
          let view = @controls.button("button")
            .on_click(fn() { seen.push(@environment.current_theme()) })
            .build()
          original_id.val = view.node_id_at_path([])
          view
        }
      }
    },
    theme=Theme(
      styles=@style.Styles().set(
        @controls.button_token,
        @style.FlexStyle().color(red),
      ),
    ),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let renderer = StyleRecorder()
  let size = @foundation.Size(width=220.0, height=80.0)
  root.paint(renderer, size~)
  let initial = root.snapshot().unwrap().tree.nodes
  assert_eq(initial.length(), 2)
  assert_eq(Some(initial[0].id), original_id.val)
  let fonts : Array[Double] = []
  let colors : Array[@foundation.Color?] = []
  root.set_wakeup(fn() {
    root.paint(renderer, size~)
    let node = root.snapshot().unwrap().tree.nodes[1]
    fonts.push(node.computed_style.unwrap().font.unwrap().point_size())
    colors.push(node.computed_style.unwrap().color)
  })
  let font = @foundation.FontSpec::default().size(26.0)
  root.set_theme(
    Theme(
      font~,
      palette=@style.Palette::dark(),
      styles=@style.Styles().set(
        @controls.button_token,
        @style.FlexStyle().color(green),
      ),
    ),
  )
  root.set_wakeup(fn() { () })
  assert_eq(fonts, [26.0])
  assert_eq(colors, [Some(green)])
  assert_false(root.needs_frame())
  let node = root.snapshot().unwrap().tree.nodes[0]
  assert_eq(Some(node.id), original_id.val)
  assert_eq(node.padding, @foundation.Insets::all(12.0))
  assert_eq(node.computed_style.unwrap().radius, Some(10.0))
  assert_eq(builds.val, 1)
  assert_true(root.click_at(size~, point=Point(x=20.0, y=20.0)))
  assert_eq(seen.length(), 1)
  assert_eq(seen[0].font, font)
  assert_eq(seen[0].tokens, @style.Theme(palette=@style.Palette::dark()).tokens)
  assert_eq(
    (
      seen[0].styles.get(token=@controls.button_token) :
      ReadOnlyArray[@style.FlexStyle]).length(),
    3,
  )
}

///|
// test "parent theme updates preserve scope state and distinguish paint from layout" {
//   let value = @reactive.signal("abc")
//   let builds = Ref(0)
//   let initial_styles = @style.Styles()
//     .add(
//       @legacy.TextInputStyle().surface(
//         @style.BoxStyle().width(160.0).padding(@foundation.Insets::all(30.0)),
//       ),
//     )
//     .set(@controls.button_token, @style.FlexStyle().height(40.0))
//   let root = @fixture.mount(
//     fn() {
//       @elements.column([
//         (@view.style_scope(
//           styles=@style.Styles().add(
//             @legacy.TextInputStyle().surface(
//               @style.BoxStyle().padding(@foundation.Insets::all(8.0)),
//             ),
//           ),
//         ) <| fn() {
//           @elements.style_scope(
//             styles=@style.Styles().set(
//               @controls.button_token,
//               @style.FlexStyle().radius(12.0),
//             ),
//           ) <| fn() {
//             builds.val += 1
//             @elements.column([
//               @legacy.text_input(value~),
//               @controls.button("inside").build(),
//             ])
//           }
//         }).build(),
//         @controls.button("outside").build(),
//       ])
//     },
//     theme=Theme(styles=initial_styles),
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   let renderer = StyleRecorder()
//   let size = @foundation.Size(width=300.0, height=240.0)
//   root.paint(renderer, size~)
//   assert_true(root.key_down(test_key_event(KeyTab)))
//   assert_true(root.key_down(test_control_key_event(KeyA)))
//   root.paint(renderer, size~)
//   let before = root.snapshot().unwrap()
//   let paint_styles = initial_styles.add(
//     @legacy.TextInputStyle().surface(
//       @style.BoxStyle().padding(@foundation.Insets::all(40.0)),
//     ),
//   )
//   root.set_theme(Theme(palette=@style.Palette::dark(), styles=paint_styles))
//   assert_eq(root.dirty(), NeedsPaint)
//   root.paint(renderer, size~)
//   let painted = root.snapshot().unwrap()
//   assert_eq(painted.frame.layout_count, before.frame.layout_count)
//   assert_eq(painted.frame.text_measure_count, before.frame.text_measure_count)
//   assert_eq(painted.tree.nodes[2].padding, @foundation.Insets::all(8.0))
//   assert_eq(painted.tree.nodes[3].computed_style.unwrap().radius, Some(12.0))
//   assert_eq(painted.tree.nodes[5].computed_style.unwrap().radius, Some(6.0))
//   let changed_theme = @style.Theme(
//     font=@foundation.FontSpec::default().size(20.0),
//     palette=@style.Palette::dark(),
//     styles=@style.Styles()
//       .add(@legacy.TextInputStyle().surface(@style.BoxStyle().width(210.0)))
//       .set(@controls.button_token, @style.FlexStyle().height(50.0)),
//   )
//   root.set_theme(changed_theme)
//   assert_eq(root.dirty(), NeedsLayout)
//   root.paint(renderer, size~)
//   let changed = root.snapshot().unwrap()
//   assert_eq(changed.tree.nodes[2].frame.size.width, 210.0)
//   assert_eq(changed.tree.nodes[2].padding, @foundation.Insets::all(8.0))
//   assert_eq(changed.tree.nodes[3].frame.size.height, 50.0)
//   assert_eq(changed.tree.nodes[5].frame.size.height, 50.0)
//   assert_eq(changed.focused_node_id, before.focused_node_id)
//   assert_eq(root.copy_text(), Some("abc"))
//   assert_eq(value.get(), "abc")
//   assert_eq(builds.val, 1)
//   for index in 0..<before.tree.nodes.length() {
//     assert_eq(changed.tree.nodes[index].id, before.tree.nodes[index].id)
//   }
//   root.set_theme(changed_theme)
//   assert_false(root.needs_frame())
// }

///|
// test "pointer input uses scope padding and updated parent font before painting" {
//   let value = @reactive.signal("abcd")
//   let root = @fixture.mount(
//     fn() {
//       @elements.column([
//         (@elements.style_scope(
//           styles=@style.Styles().add(
//             @legacy.TextInputStyle().surface(
//               @style.BoxStyle().padding(@foundation.Insets::all(40.0)),
//             ),
//           ),
//         ) <| fn() { @legacy.text_input(value~) }).build(),
//       ])
//     },
//     text_layout_system=test_text_layout_system(),
//   )
//   defer root.dispose()
//   let renderer = StyleRecorder()
//   let size = @foundation.Size(width=260.0, height=140.0)
//   root.paint(renderer, size~)
//   let id = root.snapshot().unwrap().tree.nodes[1].id
//   root.set_theme(
//     Theme(
//       font=@foundation.FontSpec::default().size(20.0),
//       styles=@style.Styles().add(
//         @legacy.TextInputStyle().surface(
//           @style.BoxStyle().width(220.0).padding(@foundation.Insets::all(5.0)),
//         ),
//       ),
//     ),
//   )
//   assert_true(root.pointer_down(size~, point=Point(x=43.0, y=50.0)))
//   assert_true(root.text_input("X"))
//   assert_eq(value.get(), "Xabcd")
//   root.paint(renderer, size~)
//   let node = root.snapshot().unwrap().tree.nodes[1]
//   assert_eq(node.id, id)
//   assert_eq(node.padding, @foundation.Insets::all(40.0))
//   assert_eq(node.frame.size.width, 220.0)
//   assert_eq(node.computed_style.unwrap().font.unwrap().point_size(), 20.0)
// }

///|
test "style scope context and subscriptions end with their dynamic branch" {
  let visible = @reactive.signal(true)
  let builds = Ref(0)
  let reads = Ref(0)
  let cleanups = Ref(0)
  let root = @runtime.mount(
    fn() {
      @view.show(fn() { visible.get() }, fn() {
        @fixture.style_scope(
          styles=@style.Styles().set(
            @controls.button_token,
            @style.FlexStyle().height(44.0),
          ),
        ) <| fn() {
          builds.val += 1
          @reactive.on_cleanup(fn() { cleanups.val += 1 })
          ignore(
            @reactive.effect(fn() {
              ignore(@environment.current_theme())
              reads.val += 1
            }),
          )
          @controls.button("branch").build()
        }
      })
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let renderer = StyleRecorder()
  let size = @foundation.Size(width=180.0, height=100.0)
  root.paint(renderer, size~)
  ignore(root.snapshot())
  assert_eq(reads.val, 1)
  root.set_theme(Theme(palette=@style.Palette::dark()))
  assert_eq(reads.val, 2)
  visible.set(false)
  root.paint(renderer, size~)
  assert_eq(cleanups.val, 1)
  root.set_theme(Theme(font=@foundation.FontSpec::default().size(20.0)))
  root.paint(renderer, size~)
  assert_eq(reads.val, 2)
  visible.set(true)
  root.paint(renderer, size~)
  assert_eq(builds.val, 2)
  assert_eq(reads.val, 3)
  let node = root.snapshot().unwrap().tree.nodes[1]
  assert_eq(node.frame.size.height, 44.0)
  assert_eq(
    root.snapshot().unwrap().tree.nodes[2].computed_style.unwrap().font
    .unwrap()
    .point_size(),
    20.0,
  )
  root.dispose()
  assert_eq(cleanups.val, 2)
  root.set_theme(Theme(palette=@style.Palette::dark()))
  assert_eq(reads.val, 3)
  assert_eq(@environment.current_theme(), Theme())
}

///|
test "style scopes can replace base styles or derive them explicitly" {
  let root = @runtime.mount(
    fn() {
      @fixture.style_scope(
        styles=@style.Styles().set(
          @controls.button_token,
          @style.FlexStyle().radius(9.0),
        ),
      ) <| fn() {
        @fixture.column([
          @fixture.style_scope(
            light_theme=@style.Theme(),
            inherit_styles=false,
            fn() { @controls.button("replace").build() },
          ).build(),
          @view.style_scope(
            light_theme=@reactive.bind(fn() {
              let parent = @environment.current_theme()
              parent.palette(Palette())
            }),
            inherit_styles=false,
            fn() { @controls.button("derive") },
          ).build(),
          (@view.style_scope(
            styles=@style.Styles().set(
              @controls.button_token,
              @style.FlexStyle().height(52.0),
            ),
          ) <| fn() { @controls.button("append") }).build(),
        ])
      }
    },
    theme=Theme(
      font=@foundation.FontSpec::default().size(20.0),
      palette=@style.Palette::dark(),
    ),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let renderer = StyleRecorder()
  let size = @foundation.Size(width=260.0, height=240.0)
  root.paint(renderer, size~)
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes.length(), 7)
  assert_eq(nodes[1].computed_style.unwrap().radius, Some(6.0))
  assert_eq(nodes[3].computed_style.unwrap().radius, Some(9.0))
  assert_eq(nodes[5].computed_style.unwrap().radius, Some(9.0))
  assert_eq(nodes[1].theme, Theme())
  assert_eq(nodes[3].theme.tokens, @style.Theme().tokens)
  assert_eq(
    nodes[5].theme.tokens,
    @style.Theme(palette=@style.Palette::dark()).tokens,
  )
  assert_eq(nodes[5].frame.size.height, 52.0)
  root.set_theme(Theme(font=@foundation.FontSpec::default().size(24.0)))
  root.paint(renderer, size~)
  let updated = root.snapshot().unwrap().tree.nodes
  assert_eq(updated[1].theme, Theme())
  assert_eq(updated[3].theme.font.point_size(), 24.0)
  assert_eq(updated[5].theme.font.point_size(), 24.0)
  assert_eq(updated[5].theme.tokens, @style.Theme().tokens)
}
