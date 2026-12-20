///|
/// An anchored command menu. Click, Enter and Space toggle it; Down and Up
/// open at the first and last enabled command. Items support arrows, Home/End,
/// prefix search and hover. Right opens a submenu, Left returns to its parent.
/// Escape dismisses the current level and outside presses dismiss the menu.
/// Choosing a command closes every level and restores focus to the anchor.
/// The optional open signal exposes the menu's internal state. on_change may
/// prevent opening or closing. A new session is created on each opening.
///
/// ```mbt check
/// test {
///   let control = @controls.menu(@typed.button("Actions"), [
///     @controls.MenuItem("Save", on_select=fn() { () }),
///     @controls.MenuItem::separator(),
///     @controls.MenuItem::submenu("More", [
///       @controls.MenuItem("Export", on_select=fn() { () }),
///     ]),
///   ])
///   ignore(control)
/// }
/// ```
pub fn menu(
  anchor : &@view.Content,
  items : ArrayView[MenuItem],
  open? : @reactive.Signal[Bool],
  style? : MenuStyle,
  placement~ : @view.PopupPlacement = BottomStart,
  on_change? : (@foundation.ChangeEvent[Bool]) -> Unit,
  disabled? : &@value.BoolValue,
) -> @view.View {
  let anchor = anchor.build()
  let open = open.unwrap_or_else(fn() { @reactive.signal(false) })
  let last = Ref(false)
  let keyboard = Ref(true)
  let keyboard_click = Ref(false)
  let items = items.to_owned()
  let style = style.unwrap_or(MenuStyle())
  let change = fn(next) {
    let before = open.peek()
    if before != next {
      ignore(
        @view.dispatch_change(
          anchor.node_id_at_path([]).unwrap(),
          next,
          on_change,
          fn() { open.set(next) },
          is_current=fn() { open.peek() == before },
        ),
      )
    }
  }
  let anchor = @view.interactive(
    on_click=fn() {
      last.val = false
      keyboard.val = keyboard_click.val
      keyboard_click.val = false
    },
    on_pointer_down=fn(_) { keyboard_click.val = false },
    handle_key_down=fn(event) {
      guard list_navigation_event(event) else { return KeyIgnored }
      match event.key {
        KeyArrowDown | KeyArrowUp => {
          if !event.repeat {
            keyboard.val = true
            last.val = event.key == KeyArrowUp
            change(true)
          }
          KeyHandled
        }
        KeyEnter | KeySpace if event.repeat => KeyHandled
        KeyEnter | KeySpace => {
          keyboard_click.val = true
          KeyIgnored
        }
        _ => KeyIgnored
      }
    },
    disabled?,
    editable=true,
    anchor,
  )
  @view.popup(anchor, open~, trigger=Click, placement~, on_change?, fn(close) {
    menu_list(items, style, close, close, keyboard, last=last.val)
  }).component("Menu")
}
