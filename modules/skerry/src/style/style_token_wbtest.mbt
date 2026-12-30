///|
test "missing token lookups do not retain temporary identities" {
  let styles = Styles()
  let sheet = StyleSheet(styles)
  for _ in 0..<1000 {
    let token : StyleToken[BoxStyle] = StyleToken("Temporary")
    ignore(freeze_style(token.as_style(), sheet))
    assert_true(styles.get(token~).is_empty())
  }
  assert_true(sheet.tokens.is_empty())
  assert_true(styles.token_index().is_empty())
}

///|
test "removed tokens release their entries and track reassignment" {
  let token : StyleToken[BoxStyle] = StyleToken("Tile")
  let other : StyleToken[BoxStyle] = StyleToken("Tile")
  let sheet = StyleSheet(Styles())
  let counts = []
  let stop = @reactive.render_effect(fn() {
    counts.push(style_layers(freeze_style(token.as_style(), sheet)).length())
  })
  defer stop()
  let rules = Styles().set(token, BoxStyle().height(10.0))
  sheet.set(rules)
  assert_eq(sheet.tokens.length(), 1)
  sheet.set(rules.set(other, BoxStyle()))
  sheet.set(Styles())
  assert_true(sheet.tokens.is_empty())
  sheet.set(rules)
  assert_eq(counts, [0, 1, 0, 1])
}

///|
test "static layers stay data-only until a dynamic family rule is installed" {
  let base = StyleLayers()
    .style(FlexStyle().width(30.0))
    .style(FlexStyle().height(10.0))
  let static_style = base.as_style()
  let sheet = StyleSheet(Styles())
  let observed = []
  let declaration = StyleDeclaration(static_style)
  let stop = declaration.observe(sheet, dynamic => observed.push(dynamic))
  defer stop()
  assert_eq(observed, [false])
  let layers = declaration.resolve(sheet)
  assert_eq(layers.length(), 2)
  let saved : FlexStyle = declaration.snapshot(layers).unwrap().get().unwrap()
  assert_eq(saved.surface.layout.width, Some(Px(30.0)))
  assert_eq(saved.surface.layout.height, Some(Px(10.0)))
  let nested = StyleLayers()
    .style(static_style)
    .style(FlexStyle().height(20.0))
    .as_style()
  let rules = Styles().add(nested)
  let snapshot : ReadOnlyArray[FlexStyle] = rules.snapshot().get()
  assert_eq(snapshot.length(), 1)
  sheet.set(rules)
  assert_eq(observed.last(), Some(false))
  let token : StyleToken[FlexStyle] = StyleToken("Dynamic")
  sheet.set(Styles().add(base.style_token(token).as_style()))
  assert_eq(observed.last(), Some(true))
  sheet.set(Styles())
  assert_eq(observed.last(), Some(false))
}
