///|
test "percentage maximum can be overridden by local bounds or disabled" {
  let base = @style.FlexStyle()
    .width(30.0)
    .height(30.0)
    .shrink(0.0)
    .max_width(@style.Percent(100.0))
    .max_height(@style.Percent(100.0))
  let size = @foundation.Size(width=12.0, height=12.0)
  let system = test_text_layout_system()
  for
    (style, width, height) in [
      (base, 12.0, 12.0),
      (base.max_width(8.0), 8.0, 12.0),
      (base.max_height(7.0), 12.0, 7.0),
      (
        base.merge(
          @style.FlexStyle()
          .max_width(@style.Length::Auto)
          .max_height(@style.Length::Auto),
        ),
        30.0,
        30.0,
      ),
    ] {
    let view = @typed.row().child(@typed.row().style(style)).build()
    let layout = view.layout(size~, text_layout_system=system)
    assert_eq(layout.children[0].width, width)
    assert_eq(layout.children[0].height, height)
  }
}

///|
test "percentage maximum respects padding and recomputes both axes on cached resize" {
  let style = @style.FlexStyle()
    .width(18.0)
    .height(18.0)
    .shrink(0.0)
    .max_width(@style.Percent(100.0))
    .max_height(@style.Percent(100.0))
  let frame = @style.FlexStyle().padding(@foundation.Insets::all(3.0))
  for
    view in [
      @typed.row().style(frame).child(@typed.row().style(style)).build(),
      @typed.column().style(frame).child(@typed.row().style(style)).build(),
    ] {
    let state = @view.LayoutState(text_layout_system=test_text_layout_system())
    defer state.dispose()
    for side in [30.0, 12.0, 6.0, 30.0] {
      let layout = state.layout(view, size=Size(width=side, height=side))
      let child = layout.children[0]
      assert_eq(child.width, 18.0.min(side - 6.0))
      assert_eq(child.height, 18.0.min(side - 6.0))
    }
  }
}

///|
test "row grow distributes free space after preferred widths padding and spacing on resize" {
  let view = @fixture.row(
    [
      @fixture.box(style=@style.BoxStyle().width(20.0).height(10.0).grow(1.0)),
      @fixture.box(style=@style.BoxStyle().width(40.0).height(10.0).grow(3.0)),
    ],
    style=@fixture.FlexStyle()
      .padding(@foundation.Insets::all(10.0))
      .spacing(10.0),
  )
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  for
    (width, first, second) in [
      (150.0, 35.0, 85.0),
      (230.0, 55.0, 145.0),
      (350.0, 85.0, 235.0),
    ] {
    let layout = state.layout(view, size=Size(width~, height=40.0))
    assert_eq(layout.children[0].x, 10.0)
    assert_eq(layout.children[0].width, first)
    assert_eq(layout.children[1].x, 20.0 + first)
    assert_eq(layout.children[1].width, second)
  }
}

///|
test "column grow uses the vertical axis and preserves a fixed sibling" {
  let view = @fixture.column([
    @fixture.box(style=@style.BoxStyle().height(10.0).grow(1.0)),
    @fixture.box(style=@style.BoxStyle().height(30.0).grow(3.0)),
    @fixture.box(style=@style.BoxStyle().height(20.0).shrink(0.0)),
  ])
  let layout = view.layout(
    size=Size(width=100.0, height=160.0),
    text_layout_system=test_text_layout_system(),
  )
  assert_eq(layout.children.map(child => child.height), [35.0, 105.0, 20.0])
  assert_eq(layout.children.map(child => child.y), [0.0, 35.0, 140.0])
}

///|
test "grow and shrink redistribute remaining space when a sibling reaches its bound" {
  let grow = @fixture.row([
    @fixture.box(style=@style.BoxStyle().width(20.0).grow(1.0).max_width(60.0)),
    @fixture.box(style=@style.BoxStyle().width(20.0).grow(1.0)),
  ])
  let shrink = @fixture.row([
    @fixture.box(
      style=@style.BoxStyle().width(100.0).shrink(1.0).min_width(80.0),
    ),
    @fixture.box(
      style=@style.BoxStyle().width(200.0).shrink(1.0).min_width(0.0),
    ),
  ])
  let system = test_text_layout_system()
  let size = @foundation.Size(width=200.0, height=20.0)
  assert_eq(
    grow.layout(size~, text_layout_system=system).children.map(child => {
      child.width
    }),
    [60.0, 140.0],
  )
  assert_eq(
    shrink.layout(size~, text_layout_system=system).children.map(child => {
      child.width
    }),
    [80.0, 120.0],
  )
}

///|
test "shrink is weighted by preferred size and zero keeps a control fixed" {
  let view = @fixture.row([
    @fixture.box(
      style=@style.BoxStyle().width(100.0).shrink(2.0).min_width(0.0),
    ),
    @fixture.box(
      style=@style.BoxStyle().width(200.0).shrink(1.0).min_width(0.0),
    ),
  ])
  let layout = view.layout(
    size=Size(width=200.0, height=32.0),
    text_layout_system=test_text_layout_system(),
  )
  assert_eq(layout.children.map(child => child.width), [50.0, 150.0])
  let fixed = @typed.row().children([
    @typed.box().style(
      @style.BoxStyle().width(180.0).height(32.0).min_width(0.0),
    ),
    //       style=@legacy.TextInputStyle().surface(
    //         @style.BoxStyle().width(180.0).height(32.0).min_width(0.0),
    //       ),
    //     ),
    @controls.button("Run").style(
      @style.FlexStyle().width(120.0).height(32.0).shrink(0.0),
    ),
  ])
  let layout = fixed
    .build()
    .layout(
      size=Size(width=200.0, height=32.0),
      text_layout_system=test_text_layout_system(),
    )
  assert_eq(layout.children.map(child => child.width), [80.0, 120.0])
}

///|
test "outer bounds apply to all styled built-ins" {
  let style = @style.BoxStyle()
    .width(200.0)
    .height(100.0)
    .min_width(40.0)
    .max_width(80.0)
    .min_height(20.0)
    .max_height(60.0)
    .padding(@foundation.Insets::all(5.0))
    .shrink(0.0)
  let children : Array[@view.View] = [
    @fixture.box(style~),
    @fixture.fill_box(100.0, style~),
    @fixture.text("ABC", style=@fixture.TextStyle().frame(style)),
    @controls.button("ABC").style(@style.FlexStyle().surface(style)).build(),
    //     @legacy.text_input(style=@legacy.TextInputStyle().surface(style)),
    @controls.checkbox()
    .label("ABC")
    .style(@style.FlexStyle().surface(style))
    .build(),
    @controls.radio()
    .label("ABC")
    .style(@style.FlexStyle().surface(style))
    .build(),
    @fixture.row([], style=@fixture.FlexStyle().surface(style)),
    @fixture.column([], style=@fixture.FlexStyle().surface(style)),
    @fixture.scroll_view(
      @fixture.box(style=@style.BoxStyle().height(200.0)),
      style~,
    ),
  ]
  for child in children {
    let view = @fixture.column([child])
    let layout = view.layout(
      size=Size(width=300.0, height=150.0),
      text_layout_system=test_text_layout_system(),
    )
    assert_eq(layout.children[0].width, 80.0)
    assert_eq(layout.children[0].height, 60.0)
  }
}

///|
test "minimum bounds win over maximum bounds and may overflow the parent" {
  let view = @fixture.column([
    @fixture.box(
      style=@style.BoxStyle()
        .width(10.0)
        .height(10.0)
        .min_width(80.0)
        .max_width(50.0)
        .min_height(40.0)
        .max_height(20.0),
    ),
  ])
  let layout = view.layout(
    size=Size(width=60.0, height=30.0),
    text_layout_system=test_text_layout_system(),
  )
  assert_eq(layout.children[0].width, 80.0)
  assert_eq(layout.children[0].height, 40.0)
}

///|
test "host root allocation overrides root bounds at initial layout and resize" {
  let view = @fixture.column(
    [],
    style=@fixture.FlexStyle().surface(
      @style.BoxStyle()
      .min_width(200.0)
      .max_width(240.0)
      .min_height(200.0)
      .max_height(240.0),
    ),
  )
  let state = @view.LayoutState(text_layout_system=test_text_layout_system())
  defer state.dispose()
  for
    size in [
      @foundation.Size(width=100.0, height=80.0),
      Size(width=300.0, height=180.0),
    ] {
    let layout = state.layout(view, size~)
    assert_eq(layout.width, size.width)
    assert_eq(layout.height, size.height)
  }
}

///|
test "flex widths reflow text and keep sibling paint and input positions consistent on resize" {
  let clicks = Ref(0)
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        @typed.row().children([
          @typed.text("abcdefghij").style(
            @typed.TextStyle().frame(
              @style.BoxStyle()
              .grow(1.0)
              .min_width(0.0)
              .max_width(60.0)
              .font(@foundation.FontSpec::default().size(10.0)),
            ),
          ),
          @controls.button("Go")
          .on_click(fn() { clicks.val += 1 })
          .style(
            @style.FlexStyle()
            .width(40.0)
            .height(12.5)
            .shrink(0.0)
            .font(@foundation.FontSpec::default().size(10.0)),
          ),
        ]),
        @controls.button("Next").style(@style.FlexStyle().height(10.0)),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  for
    (width, height, text_width, lines) in [
      (70.0, 25.0, 30.0, ["abcde", "fghij"]),
      (100.0, 12.5, 60.0, ["abcdefghij"]),
      (160.0, 12.5, 60.0, ["abcdefghij"]),
    ] {
    let size = @foundation.Size(width~, height=100.0)
    assert_true(root.click_at(size~, point=Point(x=text_width + 5.0, y=5.0)))
    let recorder = text_color_recorder()
    root.paint(recorder, size~)
    let snapshot = root.snapshot().unwrap().tree
    assert_eq(snapshot.nodes[1].frame.size.height, height)
    assert_eq(snapshot.nodes[2].frame.size.width, text_width)
    assert_eq(snapshot.nodes[5].frame.origin.y, height)
    assert_eq(
      recorder.runs
      .filter(run => run.text != "Go" && run.text != "Next")
      .map(run => run.text),
      lines,
    )
    assert_eq(
      snapshot.nodes[2].specified_style.unwrap().layout.flex.grow,
      Some(1.0),
    )
  }
  assert_eq(clicks.val, 3)
}

///|
test "growing bounded ScrollView fills remaining height and preserves content scroll and hit geometry" {
  let offset = @reactive.signal(0.0)
  let clicks = Ref(0)
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        @controls.button("Header").style(
          @style.FlexStyle().height(30.0).shrink(0.0),
        ),
        @typed.scroll_view(
          @typed.column().children(
            Array::makei(8, i => {
              @controls.button("Row \{i}")
              .on_click(fn() { clicks.val += 1 })
              .style(
                @style.FlexStyle()
                .padding(@foundation.Insets::all(0.0))
                .height(20.0)
                .shrink(0.0),
              )
            }),
          ),
        )
        .offset(offset)
        .style(@style.BoxStyle().grow(1.0).min_height(0.0).max_height(100.0)),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let recorder = text_color_recorder()
  let mut viewport_id = None
  for
    (height, viewport_height, maximum) in [
      (90.0, 60.0, 100.0),
      (140.0, 100.0, 60.0),
      (200.0, 100.0, 60.0),
    ] {
    let size = @foundation.Size(width=100.0, height~)
    offset.set(0.0)
    assert_true(
      root.scroll_at(
        size~,
        point=Point(x=10.0, y=40.0),
        delta=Point(x=0.0, y=200.0),
      ),
    )
    root.paint(recorder, size~)
    let viewport = root.snapshot().unwrap().tree.nodes[3]
    if viewport_id is Some(id) {
      assert_eq(viewport.id, id)
    } else {
      viewport_id = Some(viewport.id)
    }
    assert_eq(viewport.frame.origin.y, 30.0)
    assert_eq(viewport.frame.size.height, viewport_height)
    assert_eq(viewport.scroll.unwrap().content_size.height, 160.0)
    assert_eq(viewport.scroll.unwrap().max_offset, maximum)
    assert_eq(viewport.scroll.unwrap().offset, maximum)
    assert_eq(
      viewport.specified_style.unwrap().layout.layout.max_height,
      Some(Px(100.0)),
    )
    assert_true(
      root.click_at(size~, point=Point(x=10.0, y=30.0 + viewport_height - 10.0)),
    )
  }
  assert_eq(clicks.val, 3)
}

///|
test "percentage maximum follows allocated cross sizes without caching pixel limits" {
  let child = @typed.row().style(
    @style.FlexStyle()
    .width(18.0)
    .height(18.0)
    .shrink(0.0)
    .max_width(@style.Percent(100.0))
    .max_height(@style.Percent(100.0)),
  )
  let base = @style.FlexStyle().padding(@foundation.Insets::all(3.0))
  for
    (row, view) in [
      (
        true,
        @typed.column()
        .child(
          @typed.row().style(base.height(40.0).min_height(0.0)).child(child),
        )
        .build(),
      ),
      (
        false,
        @typed.row()
        .child(
          @typed.column().style(base.width(40.0).min_width(0.0)).child(child),
        )
        .build(),
      ),
    ] {
    let state = @view.LayoutState(text_layout_system=test_text_layout_system())
    defer state.dispose()
    for side in [50.0, 12.0, 50.0] {
      let layout = state.layout(view, size=Size(width=side, height=side))
      let frame = layout.children[0].children[0]
      assert_eq(
        if row {
          frame.height
        } else {
          frame.width
        },
        18.0.min(side - 6.0),
      )
    }
  }
}

///|
test "percent uses a hundred point scale and respects padding on both axes" {
  let parent = @style.FlexStyle().padding(@foundation.Insets::all(4.0))
  let child = @typed.row().style(
    @style.FlexStyle()
    .width(80.0)
    .height(80.0)
    .shrink(0.0)
    .max_width(@style.Percent(50.0))
    .max_height(@style.Percent(50.0)),
  )
  for
    view in [
      @typed.row().style(parent).child(child).build(),
      @typed.column().style(parent).child(child).build(),
    ] {
    let layout = view.layout(
      size=Size(width=48.0, height=24.0),
      text_layout_system=test_text_layout_system(),
    )
    assert_eq(layout.children[0].width, 20.0)
    assert_eq(layout.children[0].height, 8.0)
  }
}

///|
test "nested percentage heights use intrinsic content through public styles" {
  let half = @style.FlexStyle()
    .height(@style.Percent(50.0))
    .min_height(0.0)
    .shrink(0.0)
  let view = @typed.column()
    .child(
      @typed.column().child(
        @typed.column()
        .style(half)
        .child(
          @typed.column()
          .style(half)
          .child(
            @typed.row().style(@style.FlexStyle().height(40.0).shrink(0.0)),
          ),
        ),
      ),
    )
    .build()
  let p = view.layout(
      size=Size(width=200.0, height=200.0),
      text_layout_system=test_text_layout_system(),
    ).children[0]
  assert_eq(p.height, 40.0)
  assert_eq(p.children[0].height, 20.0)
  assert_eq(p.children[0].children[0].height, 10.0)
}
