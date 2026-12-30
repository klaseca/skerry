///|
priv struct Sender {
  root : @typed.Stack
  notify : (@foundation.ChangeEvent[String]) -> Unit
}

///|
impl @view.Content for Sender with fn build(self) {
  let notify = self.notify
  self.root.build_with(fn(child, props) {
    props
    .apply_interactive(child, activate=fn() {
      notify(@foundation.ChangeEvent("sent"))
    })
    .semantics(Button)
  })
}

///|
test "custom root retains element properties and dispatches a typed change once" {
  let disabled = @reactive.signal(true)
  let changes : Array[String] = []
  let token : @style.StyleToken[@style.BoxStyle] = @style.StyleToken("Sender")
  let sender = @typed.stack()
    .debug(name="source")
    .disabled(disabled)
    .style_token(token)
    .style(@style.BoxStyle().width(128.0))
    .accessible_name("Send")
    .child(@typed.text("Label"))
  let item = Sender::{
    root: sender,
    notify: event => changes.push(event.value),
  }
  let app = @runtime.mount(
    fn() { @typed.stack().child(item) },
    text_layout_system=test_text_layout_system(),
    theme=Theme(
      styles=@style.Styles().set(
        token,
        @style.BoxStyle().width(96.0).height(48.0),
      ),
    ),
  )
  defer app.dispose()
  let size = @foundation.Size(width=200.0, height=100.0)
  ignore(app.record_scene(size~))
  assert_false(app.key_down(test_key_event(KeyTab)))
  disabled.set(false)
  ignore(app.record_scene(size~))
  assert_true(app.key_down(test_key_event(KeyTab)))
  assert_true(app.key_down(test_key_event(KeySpace)))
  ignore(app.key_up(test_key_event(KeySpace)))
  ignore(app.record_scene(size~))
  assert_eq(changes, ["sent"])
  let node = app.snapshot().unwrap().tree.nodes[1]
  assert_eq(node.debug_name, Some("source"))
  assert_eq(node.frame.size, Size(width=128.0, height=48.0))
  assert_eq(node.semantics, Some(Button(name="Send", can_activate=true)))
}

///|
test "binding a checkbox after on_change preserves cancellation" {
  let checked = @reactive.signal(false)
  let clicks = Ref(0)
  let changes : Array[Bool] = []
  let item : @headless.Checkbox = @headless.Checkbox::root()
    .on_change(fn(event) {
      changes.push(event.value)
      event.prevent_default()
    })
    .checked(checked)
    .on_click(fn() { clicks.val += 1 })
    .child(@typed.text("Mail"))
  let app = @runtime.mount(
    fn() { item },
    text_layout_system=test_text_layout_system(),
  )
  defer app.dispose()
  assert_true(app.key_down(test_key_event(KeyTab)))
  assert_true(app.key_down(test_key_event(KeySpace)))
  assert_eq(changes, [true])
  assert_eq(clicks.val, 1)
  assert_false(checked.peek())
}
