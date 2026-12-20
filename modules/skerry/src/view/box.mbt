///|
pub fn surface_leaf(
  style : @style.BoxStyle,
  fill_height? : Double,
  disabled? : &@value.BoolValue,
) -> View {
  view_from_node({
    id: next_ui_node_id(),
    lifecycle: NodeLifecycle(),
    component_name: if fill_height is Some(_) {
      "FillBox"
    } else {
      "Box"
    },
    styles: None,
    metadata: None,
    geometry: None,
    specified_style: Some(StyleDeclaration(style)),
    make_crater: fn(_text_layout_system, styles) {
      if fill_height is Some(height) {
        return leaf_node(
          "fill-box",
          fill_box_style(height),
          @foundation.Size::zero(),
        )
      }
      leaf_node(
        "box",
        box_style(),
        Size(
          width=styles.style.layout.width.unwrap_or(0.0),
          height=styles.style.layout.height.unwrap_or(0.0),
        ),
      )
    },
    painter: box_painter(surface=true),
    events: ElementEvents(disabled?),
    reactivity: empty_reactivity(),
    children: Ref([]),
  })
}
