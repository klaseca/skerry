///|
test "style tokens have independent identities and preserve declaration order" {
  let action_token : @style.StyleToken[@typed.FlexStyle] = @style.StyleToken(
    "Action",
  )
  let other_token : @style.StyleToken[@typed.FlexStyle] = @style.StyleToken(
    "Action",
  )
  let red = @foundation.Color::rgb(r=180, g=30, b=20)
  let blue = @foundation.Color::rgb(r=10, g=20, b=180)
  let rules = @style.Styles()
    .set(action_token, @typed.FlexStyle().background(red).height(44.0))
    .set(action_token, @typed.FlexStyle().radius(10.0))
    .set(other_token, @typed.FlexStyle().background(blue))
  assert_eq(rules.get(token=action_token).length(), 2)
  let family : ReadOnlyArray[@typed.FlexStyle] = rules.get()
  assert_true(family.is_empty())
  let base = @headless.Button::root().style(
    @typed.FlexStyle().height(28.0).radius(2.0),
  )
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        base.style_token(action_token).style(@typed.FlexStyle().radius(6.0)),
        base.style_token(other_token),
        base,
      ])
    },
    theme=Theme(styles=rules),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=180.0, height=160.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  let layers = nodes[1].style_layers
  assert_eq(layers.length(), 5)
  for i in [0, 1, 4] {
    assert_true(layers[i].origin is @style.StyleOrigin::Local(_))
  }
  let previous : @typed.FlexStyle = layers[1].get().unwrap()
  let next : @typed.FlexStyle = layers[2].get().unwrap()
  assert_eq(previous.surface.layout.height, Some(28.0))
  assert_eq(next.surface.layout.height, Some(44.0))
  assert_true(
    layers[2].origin is @style.StyleOrigin::TokenRule(name="Action", rule=0, ..),
  )
  assert_true(
    layers[3].origin is @style.StyleOrigin::TokenRule(name="Action", rule=1, ..),
  )
  assert_true(
    nodes[2].style_layers[2].origin
    is @style.StyleOrigin::TokenRule(name="Action", rule=2, ..),
  )
  assert_eq(nodes[1].frame.size.height, 44.0)
  assert_eq(nodes[1].computed_style.unwrap().radius, Some(6.0))
  assert_eq(nodes[1].computed_style.unwrap().background, Some(red))
  assert_eq(nodes[2].computed_style.unwrap().background, Some(blue))
  assert_eq(nodes[2].frame.size.height, 28.0)
  assert_eq(nodes[3].computed_style.unwrap().background, None)
}

///|
test "standard controls accept their own style family through style_token" {
  let token : @style.StyleToken[@controls.ButtonStyle] = @style.StyleToken(
    "Save",
  )
  let rules = @style.Styles().set(
    token,
    @controls.ButtonStyle().surface(@style.BoxStyle().height(64.0)),
  )
  let root = @runtime.mount(
    fn() { @typed.column().child(@controls.button("Save").style_token(token)) },
    theme=Theme(styles=rules),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=180.0, height=160.0)))
  assert_eq(root.snapshot().unwrap().tree.nodes[1].frame.size.height, 64.0)
}

///|
test "one token reference follows nested and isolated style scopes" {
  let token : @style.StyleToken[@typed.FlexStyle] = @style.StyleToken("Action")
  let base = @typed.row()
    .style(@typed.FlexStyle().height(24.0))
    .style_token(token)
  let nested = @style.Styles().set(token, @typed.FlexStyle().height(48.0))
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        base,
        @view.style_scope(styles=nested, fn() { base }),
        @view.style_scope(light_theme=@style.Theme(), inherit_styles=false, fn() {
          base
        }),
      ])
    },
    theme=Theme(
      styles=@style.Styles().set(
        token,
        @typed.FlexStyle().height(32.0).background(@style.accent_token),
      ),
    ),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=180.0, height=160.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].frame.size.height, 32.0)
  assert_eq(nodes[2].frame.size.height, 48.0)
  assert_eq(
    nodes[2].computed_style.unwrap().background,
    Some(root.theme().resolve(@style.accent_token)),
  )
  assert_eq(nodes[3].frame.size.height, 24.0)
  assert_eq(nodes[3].computed_style.unwrap().background, None)
}

///|
test "style tokens update mounted text without remounting or stale subscriptions" {
  let token : @style.StyleToken[@typed.TextStyle] = @style.StyleToken("Caption")
  let color = @reactive.signal(@foundation.Color::black())
  let builds = Ref(0)
  let root = @runtime.mount(
    fn() {
      builds.val += 1
      @typed.text("Label").style_token(token)
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=60.0)
  ignore(root.record_scene(size~))
  let before = root.snapshot().unwrap()
  root.set_theme(
    Theme(
      styles=@style.Styles().set(
        token,
        @typed.TextStyle::computed(fn() {
          @typed.TextStyle().color(color.get())
        }),
      ),
    ),
  )
  ignore(root.record_scene(size~))
  color.set(@foundation.Color::white())
  assert_eq(root.dirty(), NeedsPaint)
  ignore(root.record_scene(size~))
  let painted = root.snapshot().unwrap()
  assert_eq(
    painted.tree.nodes[0].computed_style.unwrap().color,
    Some(color.get()),
  )
  assert_eq(painted.frame.layout_count, before.frame.layout_count)
  root.set_theme(
    Theme(
      styles=@style.Styles().set(
        token,
        @typed.TextStyle().font(@foundation.FontSpec::default().size(30.0)),
      ),
    ),
  )
  assert_eq(root.dirty(), NeedsLayout)
  ignore(root.record_scene(size~))
  color.set(@foundation.Color::black())
  assert_eq(root.dirty(), Clean)
  assert_eq(root.snapshot().unwrap().tree.nodes[0].id, before.tree.nodes[0].id)
  assert_eq(builds.val, 1)
}

///|
test "unassigned nested token is empty and recovers after theme removal" {
  let token : @style.StyleToken[@style.BoxStyle] = @style.StyleToken("Surface")
  let root = @runtime.mount(
    fn() {
      @typed.column().child(
        @typed.row().style(@typed.FlexStyle().surface(token.as_style())),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=80.0)
  let themed = @style.Theme(
    styles=@style.Styles().set(token, @style.BoxStyle().height(40.0)),
  )
  for
    (theme, height) in [
      (@style.Theme(), 0.0),
      (themed, 40.0),
      (@style.Theme(), 0.0),
    ] {
    root.set_theme(theme)
    ignore(root.record_scene(size~))
    assert_eq(root.snapshot().unwrap().tree.nodes[1].frame.size.height, height)
  }
}

///|
test "the last declaration wins on either side of style_token" {
  let box_token : @style.StyleToken[@style.BoxStyle] = @style.StyleToken("Tile")
  let image_token : @style.StyleToken[@typed.ImageStyle] = @style.StyleToken(
    "Icon",
  )
  let icon = test_image(12, 12)
  let root = @runtime.mount(
    fn() {
      @typed.column()
      .style(@typed.FlexStyle().align_items(Start))
      .children([
        @typed.box()
        .style_token(box_token)
        .style(@style.BoxStyle().height(22.0)),
        @typed.image(icon)
        .style(@typed.ImageStyle().height(16.0))
        .style_token(image_token),
      ])
    },
    theme=Theme(
      styles=@style.Styles()
        .set(box_token, @style.BoxStyle().width(80.0).height(30.0))
        .set(image_token, @typed.ImageStyle().width(32.0).height(26.0)),
    ),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=180.0, height=120.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].frame.size, Size(width=80.0, height=22.0))
  assert_eq(nodes[2].frame.size, Size(width=32.0, height=26.0))
}

///|
test "family rules precede explicit declarations and tokens in call order" {
  let a : @style.StyleToken[@typed.FlexStyle] = @style.StyleToken("A")
  let b : @style.StyleToken[@typed.FlexStyle] = @style.StyleToken("B")
  let row = @typed.row().style(@typed.FlexStyle().height(10.0))
  let rules = @style.Styles()
    .set(b, @typed.FlexStyle().height(40.0))
    .set(a, @typed.FlexStyle().height(30.0))
    .add(@typed.FlexStyle().height(20.0))
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        row,
        row.style_token(a).style_token(b),
        row.style_token(b).style_token(a),
        @typed.row(),
      ])
    },
    theme=Theme(styles=rules),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=180.0, height=160.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  assert_eq(nodes[1].frame.size.height, 10.0)
  assert_eq(nodes[2].frame.size.height, 40.0)
  assert_eq(nodes[3].frame.size.height, 30.0)
  assert_eq(nodes[4].frame.size.height, 20.0)
  let layers = nodes[2].style_layers
  assert_eq(layers.length(), 4)
  assert_true(layers[0].origin is @style.StyleOrigin::ThemeRule(..))
  assert_true(layers[1].origin is @style.StyleOrigin::Local(_))
  assert_true(layers[2].origin is @style.StyleOrigin::TokenRule(name="A", ..))
  assert_true(layers[3].origin is @style.StyleOrigin::TokenRule(name="B", ..))
}

///|
fn[T : @typed.BoxStyled] styled_tile(
  tile : T,
  token : @style.StyleToken[@style.BoxStyle],
) -> T {
  tile
  .style(@style.BoxStyle().height(12.0).radius(1.0))
  .style_token(token)
  .style(@style.BoxStyle().height(24.0))
}

///|
test "BoxStyled keeps local overrides across box, stack and scroll view" {
  let token : @style.StyleToken[@style.BoxStyle] = @style.StyleToken("Tile")
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        styled_tile(@typed.box(), token),
        styled_tile(@typed.stack(), token),
        styled_tile(@typed.scroll_view(@typed.box()), token),
      ])
    },
    theme=Theme(
      styles=@style.Styles().set(
        token,
        @style.BoxStyle()
        .height(48.0)
        .radius(9.0)
        .background(@style.accent_token),
      ),
    ),
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  ignore(root.record_scene(size=Size(width=180.0, height=160.0)))
  let nodes = root.snapshot().unwrap().tree.nodes
  for i in [1, 2, 3] {
    assert_true(nodes[i].style_layers[0].origin is @style.StyleOrigin::Local(_))
    assert_eq(nodes[i].frame.size.height, 24.0)
    assert_eq(nodes[i].computed_style.unwrap().radius, Some(9.0))
  }
}

///|
test "reactive declarations override the theme without rebuilding the text" {
  let color = @reactive.signal(@foundation.Color::black())
  let root = @runtime.mount(
    fn() {
      @typed.text("Mail").style(
        @typed.TextStyle::computed(fn() {
          @typed.TextStyle().color(color.get())
        }),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=140.0, height=40.0)
  ignore(root.record_scene(size~))
  let before = root.snapshot().unwrap().tree.nodes[0]
  assert_eq(before.computed_style.unwrap().color, Some(color.get()))
  let red = @foundation.Color::rgb(r=230, g=0, b=20)
  root.set_theme(
    Theme(styles=@style.Styles().add(@typed.TextStyle().color(red))),
  )
  color.set(@foundation.Color::white())
  ignore(root.record_scene(size~))
  assert_eq(
    root.snapshot().unwrap().tree.nodes[0].computed_style.unwrap().color,
    Some(color.get()),
  )
  root.set_theme(Theme())
  ignore(root.record_scene(size~))
  let after = root.snapshot().unwrap().tree.nodes[0]
  assert_eq(after.id, before.id)
  assert_eq(after.computed_style.unwrap().color, Some(color.get()))
  color.set(@foundation.Color::black())
  assert_eq(root.dirty(), NeedsPaint)
}

///|
test "separate calls preserve state boundaries while merge combines static fields" {
  let black = @foundation.Color::black()
  let white = @foundation.Color::white()
  let a = @typed.FlexStyle()
    .height(30.0)
    .hovered(@style.Appearance().background(black))
  let b = @typed.FlexStyle().background(white)
  let root = @runtime.mount(
    fn() {
      @typed.column().children([
        @headless.Button::root().style(a).style(b),
        @headless.Button::root().style(a.merge(b)),
      ])
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=120.0, height=100.0)
  ignore(root.record_scene(size~))
  for i, expected in [white, black] {
    let point = @foundation.Point(x=5.0, y=if i == 0 { 5.0 } else { 35.0 })
    ignore(root.pointer_move(size~, point~))
    ignore(root.record_scene(size~))
    let node = root.snapshot().unwrap().tree.nodes[i + 1]
    assert_true(node.state.hovered)
    assert_eq(node.computed_style.unwrap().background, Some(expected))
  }
}
