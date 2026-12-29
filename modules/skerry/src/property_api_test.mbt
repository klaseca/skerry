///|
// test "public API exposes typed cancelable control proposals" {
//   let event : @foundation.ChangeEvent[(Int32, String)] = ChangeEvent(
//     (1, "next"),
//   )
//   assert_eq(event.value, (1, "next"))
//   assert_false(event.default_prevented())
//   event.prevent_default()
//   assert_true(event.default_prevented())
//   ignore(
//     @controls.checkbox("")
//     .on_change(fn(change) { change.prevent_default() })
//     .build(),
//   )
//   ignore(
//     @controls.radio().on_change(fn(change) { change.prevent_default() }).build(),
//   )
//   ignore(@legacy.text_input(on_change=fn(change) { change.prevent_default() }))
// }

///|
// test "public API style lookup retains concrete component types" {
//   let declaration = @style.FlexStyle().radius(12.0)
//   let theme = @style.Theme(styles=@style.Styles().add(declaration))
//   assert_eq((theme.styles.get() : ReadOnlyArray[@style.FlexStyle]), [
//     declaration,
//   ])
//   assert_eq(
//     (theme.styles.get() : ReadOnlyArray[@legacy.TextInputStyle]).length(),
//     0,
//   )
// }

///|
fn numeric_property(value : &@value.DoubleValue) -> @reactive.Binding[Double] {
  value.to_binding()
}

///|
test "public API exposes direct fixed type sources and explicit constant or derived bindings" {
  let busy = @reactive.signal(false)
  let title = @reactive.signal("Title")
  let fixed = @controls.button("Unavailable")
    .disabled(@reactive.val(true))
    .build()
  let direct = @controls.button("Save").disabled(busy).build()
  let derived = @controls.button("Save")
    .disabled(@reactive.bind(() => !busy.get()))
    .build()
  assert_false(fixed.is_enabled_path([]))
  ignore(direct)
  ignore(derived)
  ignore(@fixture.text("Heading"))
  ignore(@fixture.text(title))
  ignore(@fixture.text(@reactive.bind(() => "Title: \{title.get()}")))
  assert_eq(numeric_property(12.0).constant_value(), Some(12.0))
  assert_eq(numeric_property(@reactive.val(12.0)).constant_value(), Some(12.0))
  let count = @reactive.signal(3.0)
  assert_eq(numeric_property(count).get(), 3.0)
}

///|
test "public API generic binding factories preserve application payload types" {
  let initial = @reactive.val((7, "selected"))
  let model = @reactive.signal((8, "current"))
  let direct : @reactive.Binding[(Int32, String)] = model.bind()
  let derived = @reactive.bind(() => (model.get().0 + 1, "next"))
  assert_eq(initial.constant_value(), Some((7, "selected")))
  assert_eq(direct.get(), (8, "current"))
  assert_eq(derived.get(), (9, "next"))
}

///|
test "public API exposes Computed get direct properties and generic bind" {
  let count = @reactive.signal(1)
  let title : @reactive.Computed[String] = @reactive.computed(() => {
    "Count: \{count.get()}"
  })
  let blocked = @reactive.computed(() => count.get() < 2)
  let number = @reactive.computed(() => count.get().to_double() * 2.0)
  ignore(@fixture.text(title))
  ignore(@controls.button("Save").disabled(blocked).build())
  assert_eq(title.get(), "Count: 1")
  assert_eq(numeric_property(number).get(), 2.0)
  let payload = @reactive.computed(() => (count.get(), "selected"))
  let binding : @reactive.Binding[(Int32, String)] = payload.bind()
  count.set(2)
  assert_eq(title.get(), "Count: 2")
  assert_false(blocked.get())
  assert_eq(binding.get(), (2, "selected"))
}

///|
// test "public API exposes reactive control labels placeholders and radio group label factories" {
//   let title = @reactive.signal("Title")
//   let computed = @reactive.computed(() => "Label: \{title.get()}")
//   let views = [
//     @controls.button(title).build(),
//     @controls.checkbox(computed).build(),
//     @controls.radio().label(title.bind()).build(),
//     @legacy.text_input(placeholder=@reactive.bind(() => title.get())),
//     @controls.button(@reactive.val("Constant")).build(),
//   ]
//   assert_eq(views.length(), 5)
//   let selected = @reactive.signal(1)
//   let label : (Int32) -> String = option => option.to_string()
//   ignore(@legacy.radio_group(selected, [1, 2], label~))
//   ignore(@legacy.radio_group(selected, [1, 2], label=fn(_) { title }))
//   ignore(@legacy.radio_group(selected, [1, 2], label=fn(_) { computed }))
//   ignore(
//     @legacy.radio_group(selected, [1, 2], label=fn(option) {
//       @reactive.bind(() => "\{title.get()} \{option}")
//     }),
//   )
// }
