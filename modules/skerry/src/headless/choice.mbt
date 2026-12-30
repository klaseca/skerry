///|
fn dispatch_choice_change(
  id : Int32,
  model : @reactive.Signal[Bool],
  next : Bool,
  change : ((@foundation.ChangeEvent[Bool]) -> Unit)?,
) -> Unit {
  ignore(
    @view.dispatch_change(id, next, change, fn() { model.set(next) }, is_current=fn() {
      model.peek() != next
    }),
  )
}
