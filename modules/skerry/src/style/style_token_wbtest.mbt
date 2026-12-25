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
