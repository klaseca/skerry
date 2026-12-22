///|
pub fn[T : Eq, L : @value.StringValue] radio_group(
  selected : @reactive.Signal[T],
  options : Array[T],
  label~ : (T) -> L,
  style? : @elements.FlexStyle,
  item_style? : @typed.RadioStyle,
  item_disabled? : (T) -> Bool,
  on_change? : (@foundation.ChangeEvent[T]) -> Unit,
  disabled? : &@value.BoolValue,
) -> @view.View {
  let options = options.copy()
  let item_style = item_style.unwrap_or(@typed.RadioStyle())
  let generation = Ref(0)
  let children = Array::makei(options.length(), index => {
    let value = options[index]
    let read = fn() { selected.get() == value }
    let events : @view.ViewProperties = Default::default()
    let events = match item_disabled {
      None => events
      Some(predicate) =>
        events.disabled(@reactive.bind(fn() { predicate(value) }))
    }
    let text = @view.TextContent(label(value))
    let child = @view.element(
      component_name="Radio",
      style=item_style,
      measure=fn(context) {
        let style = resolved_radio_style(context.styles)
        choice_measure_func(
          text.get(),
          context.font,
          choice_indicator_size(@style.style_value(style.indicator)),
          style_length(style.gap.unwrap_or(8.0)),
          context.text_layout_system,
        )
      },
      painter=radio_painter(text).with_selection(),
      reactivity=@view.Reactivity().with_text(text),
    )
    let id = child.node_id_at_path([]).unwrap()
    events
    .apply_interactive(child, editable=true, activate=fn() {
      // A nested activation supersedes a pending change, even on another item.
      generation.val += 1
      let current = generation.val
      if !read() {
        ignore(
          @view.dispatch_change(
            id,
            value,
            on_change,
            fn() { selected.set(value) },
            is_current=fn() { generation.val == current },
          ),
        )
      }
    })
    .semantics(Radio, selected=@reactive.bind(read))
  })
  @elements.column(style?, children, disabled?)
  .component("RadioGroup")
  .focus_group(fn() {
    let current = selected.peek()
    for index, option in options {
      if option == current {
        return children[index].node_id_at_path([])
      }
    }
    None
  })
}
