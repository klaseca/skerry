///|
/// Provide clipping and scroll geometry for one child. The offset is
/// sampled during layout and paint without modifying the caller's signal.
pub fn viewport(
  child : View,
  style : @style.BoxStyle,
  scroll : ScrollSpec,
  component_name~ : String = "Viewport",
  events~ : ElementEvents = ElementEvents(),
  painter~ : Painter = box_painter(),
) -> View {
  let { axis, offset, gutter, .. } = scroll
  let nodes = Ref([child.node])
  view_from_node({
    id: next_ui_node_id(),
    lifecycle: NodeLifecycle(),
    component_name,
    styles: None,
    metadata: None,
    semantics: None,
    indicator_for: None,
    visual_selection: None,
    specified_style: Some(StyleDeclaration(style)),
    geometry: Some({
      translation: Point(x=0.0, y=0.0),
      clip_frame: false,
      scroll: Some(scroll),
      theme: None,
      anchor: false,
      overlay: None,
    }),
    make_crater: fn(text_layout_system, styles) {
      let padding = styles.style.layout.padding.unwrap_or(
        @foundation.Insets::all(0.0),
      )
      let padding = match axis {
        Vertical => { ..padding, right: padding.right + gutter, }
        Horizontal => { ..padding, bottom: padding.bottom + gutter, }
      }
      let viewport = {
        ..flex_style({
          ..flex_spec(
            axis,
            @style.FlexStyle().surface(styles.style.padding(padding)),
          ),
          spacing: 0.0,
        }),
        overflow_x: Hidden,
        overflow_y: Hidden,
        min_width: Length(0.0),
        min_height: Length(0.0),
      }
      let children = nodes.val.map(node => {
        let crater = node.crater(text_layout_system, styles)
        with_node_style(crater, { ..crater.style, flex_shrink: 0.0, })
      })
      @crater_node.Node::new("scroll-view", viewport, children)
    },
    painter,
    events,
    reactivity: paint_reactivity(
      fn() { ignore(offset.get()) },
      geometry_changed=true,
    ),
    children: nodes,
  })
}

///|
/// Route logical deltas to the deepest eligible scroll viewport under the point.
/// At an axis boundary the event bubbles to an enclosing viewport. A partial
/// movement consumes the event; remaining delta is not split between viewports.
pub fn LayoutState::scroll_at(
  self : LayoutState,
  view : View,
  size~ : @foundation.Size,
  point~ : @foundation.Point,
  delta~ : @foundation.Point,
) -> Bool {
  view.with_scope(fn() {
    guard !self.disposed else { return false }
    if (delta.x == 0.0 || delta.x != delta.x) &&
      (delta.y == 0.0 || delta.y != delta.y) {
      return false
    }
    let geometry = self.input_geometry(view, size)
    guard !self.disposed else { return false }
    guard hit_test_tree(view.node, geometry, point, [], for_scroll=true)
      is HitFound(target) else {
      return false
    }
    for depth in target.path.length()>=..0 {
      let path = target.path[:depth].to_owned()
      if node_at_path(view.node, path, 0) is Some(node) && node.is_overlay() {
        break
      }
      if input_node_at_path(view.node, path, 0) is Some(node) &&
        geometry_at_path(geometry, path, 0)
        is Some({ scroll: Some(scroll), clip, .. }) &&
        (
          clip_contains(clip.intersect(scroll.viewport), point) ||
          (
            scroll.scrollbar is Some(bar) &&
            clip_contains(clip.intersect(bar.track), point)
          )
        ) &&
        node.geometry is Some({ scroll: Some(spec), .. }) {
        let amount = match spec.axis {
          Vertical => delta.y
          Horizontal => delta.x
        }
        if amount == amount && amount != 0.0 {
          let next = clamped_scroll_offset(
            scroll.offset + amount,
            scroll.max_offset,
          )
          if next != scroll.offset {
            spec.offset.set(next)
            return true
          }
        }
      }
    }
    false
  })
}
