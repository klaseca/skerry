///|
priv struct TextSpec {
  text : TextContent
}

///|
pub fn text_leaf(
  value : TextContent,
  style : @style.StyleDeclaration,
  disabled? : &@value.BoolValue,
) -> View {
  let id = value.id
  let spec = { text: value, }
  view_from_node({
    lifecycle: NodeLifecycle(),
    id,
    component_name: "Text",
    styles: None,
    metadata: None,
    geometry: None,
    specified_style: Some(style),
    make_crater: fn(text_layout_system, styles) {
      let font = styles.resolved_font()
      text_node(
        "text",
        content_style(styles.style, font),
        text_measure_func(spec, text_layout_system, font),
        spec.text.get(),
      )
    },
    painter: text_painter(spec),
    events: ElementEvents(disabled?),
    reactivity: text_reactivity(value),
    children: Ref([]),
  })
}
