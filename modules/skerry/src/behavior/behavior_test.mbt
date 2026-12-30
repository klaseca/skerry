///|
test "both behaviors propose without writing to the model" {
  let state = @reactive.signal(false)
  let checkbox = @behavior.CheckboxBehavior(checked=state)
  let radio = @behavior.RadioBehavior(selected=state)
  assert_true(checkbox.proposal())
  assert_eq(radio.proposal(), Some(true))
  assert_false(state.peek())
  state.set(true)
  assert_false(checkbox.proposal())
  assert_eq(radio.proposal(), None)
  assert_true(state.peek())
}
