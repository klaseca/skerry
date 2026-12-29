///|
test "hover enters ancestors once and exits descendants before ancestors" {
  let events : Array[String] = []
  let root = @fixture.mount(
    fn() {
      @fixture.column(
        [
          @view.element(
            style=@style.BoxStyle().height(40.0),
            painter=@view.Painter::empty(),
            events=@view.ElementEvents(on_hover=fn(hovered) {
              events.push("first \{hovered}")
            }),
          ),
          @fixture.box(style=@style.BoxStyle().height(40.0)).on_hover(fn(
            hovered,
          ) {
            events.push("second \{hovered}")
          }),
        ],
        style=@fixture.FlexStyle().width(80.0).height(80.0),
      ).on_hover(fn(hovered) { events.push("parent \{hovered}") })
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=160.0, height=160.0)
  ignore(root.pointer_move(size~, point=Point(x=10.0, y=10.0)))
  assert_eq(events, ["parent true", "first true"])
  ignore(root.pointer_move(size~, point=Point(x=12.0, y=12.0)))
  assert_eq(events.length(), 2)
  ignore(root.pointer_move(size~, point=Point(x=10.0, y=50.0)))
  assert_eq(events, ["parent true", "first true", "first false", "second true"])
  assert_false(root.key_down(test_key_event(KeyTab)))
  root.pointer_leave()
  assert_eq(events, [
    "parent true", "first true", "first false", "second true", "second false", "parent false",
  ])
  root.pointer_leave()
  assert_eq(events.length(), 6)
}

///|
test "hover callbacks do not enter a target detached by an exit callback" {
  let visible = @reactive.signal(true)
  let events : Array[String] = []
  let root = @fixture.mount(
    fn() {
      @fixture.column(
        [
          @fixture.box(style=@style.BoxStyle().height(40.0)).on_hover(fn(
            hovered,
          ) {
            events.push("first \{hovered}")
            if !hovered {
              visible.set(false)
            }
          }),
          @fixture.show(fn() { visible.get() }, fn() {
            @fixture.box(style=@style.BoxStyle().height(40.0)).on_hover(fn(
              hovered,
            ) {
              events.push("second \{hovered}")
            })
          }).build(),
        ],
        style=@fixture.FlexStyle().width(80.0),
      )
    },
    text_layout_system=test_text_layout_system(),
  )
  defer root.dispose()
  let size = @foundation.Size(width=160.0, height=160.0)
  ignore(root.pointer_move(size~, point=Point(x=10.0, y=10.0)))
  ignore(root.pointer_move(size~, point=Point(x=10.0, y=50.0)))
  assert_eq(events, ["first true", "first false"])
  root.pointer_leave()
  assert_eq(events.length(), 2)
}
