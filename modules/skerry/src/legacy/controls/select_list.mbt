///|
fn[T : Eq] select_list(
  state : SelectState[T],
  style : SelectStyle,
  on_change : ((@foundation.ChangeEvent[T?]) -> Unit)?,
  close : () -> Unit,
) -> @view.View {
  let session = ListNavigation()
  for index, option in state.options {
    let value = option.value
    let content = @view.TextContent(option.label)
    session.labels.push(content)
    let option_style = style
      .select(fn(s) {
        if state.selected.get() == Some(value) {
          s.option.merge(s.selected)
        } else {
          s.option
        }
      })
      .merge(@typed.ButtonStyle().surface(@style.BoxStyle().shrink(0.0)))
    let commit = fn() {
      guard session.enabled(index) else { return }
      if state.pending is Some(old) {
        old.val = true
      }
      let superseded = Ref(false)
      state.pending = Some(superseded)
      let before = state.selected.peek()
      if before == Some(value) {
        close()
      } else {
        ignore(
          @view.dispatch_change(
            content.id,
            Some(value),
            on_change,
            fn() {
              state.selected.set(Some(value))
              close()
            },
            is_current=fn() {
              !superseded.val &&
              session.enabled(index) &&
              state.selected.peek() == before
            },
          ),
        )
      }
    }
    let entry = @view.element(
      component_name="SelectOption",
      style=option_style,
      padding=@foundation.Insets::symmetric(horizontal=12.0, vertical=8.0),
      measure=fn(context) {
        list_item_measure(
          content.get(),
          context.font,
          context.text_layout_system,
        )
      },
      painter=select_option_painter(content, fn() {
        state.selected.peek() == Some(value)
      }),
      events=@view.ElementEvents(
        focusable=true,
        editable=true,
        disabled=option.disabled,
        on_focus=fn() { session.active = Some(index) },
        on_click=commit,
        handle_text_input=fn(text) { session.search(text) },
        handle_key_down=fn(event) {
          guard list_navigation_event(event) else { return KeyIgnored }
          match event.key {
            KeyArrowDown | KeyArrowUp => {
              session.prefix = ""
              session.step(event.key == KeyArrowDown)
              KeyHandled
            }
            KeyHome | KeyEnd => {
              session.prefix = ""
              if session.edge(last=event.key == KeyEnd) is Some(target) {
                session.focus(target)
              }
              KeyHandled
            }
            KeyArrowLeft | KeyArrowRight => KeyHandled
            KeyEnter | KeySpace => {
              if !event.repeat {
                commit()
              }
              KeyHandled
            }
            _ => KeyIgnored
          }
        },
      ),
      reactivity=@view.Reactivity(mount=fn(host) {
        session.host = Some(host)
        fn() { session.host = None }
      }).with_text(content),
    )
    session.entries.push(entry)
  }
  let list = @elements.column(
    session.entries,
    style=@elements.FlexStyle()
      .spacing(0.0)
      .justify_content(Start)
      .align_items(Stretch),
  ).focus_group(fn() {
    if session.active is Some(index) && session.enabled(index) {
      return session.entries[index].node_id_at_path([])
    }
    let preferred = match state.opening {
      Search(text) => {
        let prefix = text.to_lower()
        session.last_input = session.host.map(host => host.now()).unwrap_or(0.0)
        let target = session.find(prefix, 0)
        session.prefix = if target is Some(_) { prefix } else { "" }
        target
      }
      First => session.edge()
      Last => session.edge(last=true)
      Current => {
        let current = state.selected.peek()
        for index, option in state.options {
          if current == Some(option.value) && session.enabled(index) {
            break Some(index)
          }
        } nobreak {
          None
        }
      }
    }
    let preferred = match preferred {
      Some(_) => preferred
      None => session.edge(last=state.opening is Last)
    }
    state.opening = Current
    preferred.bind(index => session.entries[index].node_id_at_path([]))
  })
  let list_style = @style.BoxStyle()
    .padding(@foundation.Insets::all(4.0))
    .merge(style.select(s => s.list))
  @elements.scroll_view(list, style=list_style, scrollbar_gutter=true).component(
    "SelectList",
  )
}
