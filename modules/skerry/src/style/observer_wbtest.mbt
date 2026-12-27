///|
test "removing a style observer during notification skips pending callbacks and preserves order" {
  let sheet = StyleSheet(Styles())
  let declaration = StyleDeclaration(FlexStyle())
  let events = []
  let mut cancel = fn() { () }
  let first = declaration.observe(sheet, fn(_) {
    events.push(1)
    cancel()
  })
  defer first()
  cancel = declaration.observe(sheet, _ => events.push(2))
  let last = declaration.observe(sheet, _ => events.push(3))
  defer last()
  sheet.set(Styles().add(FlexStyle().width(30.0)))
  cancel()
  sheet.set(Styles())
  assert_eq(events, [1, 2, 3, 1, 3, 1, 3])
}

///|
test "static style family mount and disposal" (b : @bench.T) {
  let declaration = StyleDeclaration(FlexStyle())
  let sheet = StyleSheet(Styles())
  for count in [10, 100, 1000] {
    b.bench(name="observers-\{count}", fn() {
      let stops = Array::makei(count, _ => declaration.observe(sheet, _ => ()))
      for stop in stops {
        stop()
      }
    })
  }
}
