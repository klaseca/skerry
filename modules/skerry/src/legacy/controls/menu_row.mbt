///|
// Only actionable entries register a row. Submenus supply expansion behavior;
// the shared row owns focus, typeahead and pointer/keyboard dispatch.
fn MenuSession::row(
  self : MenuSession,
  label : @reactive.Binding[String],
  disabled : @reactive.Binding[Bool],
  on_activate~ : (Int32) -> Unit,
  on_expand? : (Int32) -> Unit,
  expanded? : () -> Bool,
) -> (Int32, @view.View) {
  let navigation = self.navigation
  let index = navigation.entries.length()
  let content = @view.TextContent(label)
  navigation.labels.push(content)
  let activate = fn() { if navigation.enabled(index) { on_activate(index) } }
  let entry = @view.element(
    component_name="MenuItem",
    style=self.style
      .select(s => s.item)
      .merge(@typed.ButtonStyle().surface(@style.BoxStyle().shrink(0.0))),
    padding=@foundation.Insets::symmetric(horizontal=12.0, vertical=8.0),
    measure=fn(context) {
      list_item_measure(content.get(), context.font, context.text_layout_system)
    },
    painter=menu_item_painter(content, () => self.keyboard.val, expanded?),
    events=@view.ElementEvents(
      focusable=true,
      disabled~,
      on_focus=fn() { if self.keyboard.val { self.focused(index) } },
      on_click=activate,
      on_pointer_move=fn(_) {
        self.keyboard_mode(false)
        if navigation.active != Some(index) {
          self.focused(index)
          navigation.focus(index)
        }
        if on_expand is Some(expand) {
          expand(index)
        }
      },
      handle_text_input=fn(text) {
        self.keyboard_mode(true)
        navigation.search(text)
      },
      handle_key_down=fn(event) {
        guard list_navigation_event(event) else { return KeyIgnored }
        self.keyboard_mode(true)
        match event.key {
          KeyArrowDown | KeyArrowUp => {
            navigation.prefix = ""
            navigation.step(event.key == KeyArrowDown)
            KeyHandled
          }
          KeyHome | KeyEnd => {
            navigation.prefix = ""
            if navigation.edge(last=event.key == KeyEnd) is Some(target) {
              navigation.focus(target)
            }
            KeyHandled
          }
          KeyArrowRight => {
            if on_expand is Some(expand) {
              expand(index)
            }
            KeyHandled
          }
          KeyArrowLeft | KeyEscape => {
            (self.close)()
            KeyHandled
          }
          KeyEnter | KeySpace => {
            if !event.repeat {
              if navigation.active is Some(_) {
                activate()
              } else if navigation.edge() is Some(target) {
                self.focused(target)
                navigation.focus(target)
              }
            }
            KeyHandled
          }
          _ => KeyIgnored
        }
      },
    ),
    reactivity=@view.Reactivity(mount=fn(host) {
      navigation.host = Some(host)
      fn() { navigation.host = None }
    }).with_text(content),
  )
  navigation.entries.push(entry)
  (index, entry)
}
