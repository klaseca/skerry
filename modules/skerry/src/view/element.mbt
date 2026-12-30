///|
/// Content measurement in logical units. Layout adds padding and border.
pub type Measure = (Double, Double) -> @foundation.IntrinsicSize

///|
/// Applied values for one element's measurement. Reading these never invokes
/// a style producer; the host has already materialized reactive declarations.
pub struct MeasureContext {
  text_layout_system : @text.TextLayoutSystem
  theme : @style.Theme
  font : @foundation.FontSpec
  style : @style.BoxStyle
  styles : ReadOnlyArray[@style.StyleDeclaration]
}

///|
/// Content measures inside the styled frame. Intrinsic uses the supplied
/// measurement as the outer size. FillWidth occupies the available width
/// at a fixed height. Text preserves the applied string for text layout.
pub(all) enum LeafLayout {
  Content
  Intrinsic
  FillWidth(Double)
  Text
}

///|
/// Build a leaf with the same layout, input, styles and lifecycle as
/// built-in views. The optional measure callback supplies intrinsic content
/// dimensions. Without it, the leaf has no intrinsic content size: styles and
/// its parent determine its box. Padding is a fallback; an explicit root style
/// takes precedence. Configure disabled state through events. The component
/// name is diagnostic only.
pub fn[S : @style.StyleSpec] element(
  style~ : S,
  layout~ : LeafLayout = Content,
  measure? : (MeasureContext) -> Measure,
  painter~ : Painter,
  events~ : ElementEvents = ElementEvents(),
  reactivity~ : Reactivity = Reactivity(),
  padding~ : @foundation.Insets = @foundation.Insets::all(0.0),
  component_name~ : String = "Custom",
) -> View {
  let id = match reactivity.text_value {
    Some(text) => text.id
    None =>
      match reactivity.image_value {
        Some(image) => image.id
        None => next_ui_node_id()
      }
  }
  view_from_node({
    id,
    lifecycle: NodeLifecycle(),
    component_name,
    styles: None,
    metadata: None,
    semantics: None,
    indicator_for: None,
    visual_selection: None,
    geometry: None,
    specified_style: Some(StyleDeclaration(style)),
    make_crater: fn(text_layout_system, styles) {
      let font = styles.resolved_font()
      let style = styles.style
      let style = style.padding(style.layout.padding.unwrap_or(padding))
      let layout_style = match layout {
        Content | Text => content_style(style, font)
        Intrinsic => {
          // Pixel dimensions are intrinsic preferences and still allow stretch.
          // Only the layout engine knows the basis for percentages.
          let size = style.layout
          apply_frame_size(@css_style.Style::default(), {
            width: size.width.filter(v => v is Percent(_)),
            height: size.height.filter(v => v is Percent(_)),
          })
        }
        FillWidth(height) =>
          {
            ..@css_style.Style::default(),
            width: Percent(1.0),
            height: Length(height),
          }
      }
      match measure {
        Some(measure) => {
          let measured = measure({
            text_layout_system,
            theme: styles.theme,
            font,
            style,
            styles: styles.declarations,
          })
          let layout_style = match reactivity.image_value {
            Some(image) if layout_style.width is Auto &&
              (
                style.layout.height is Some(Px(_) | Percent(_)) ||
                style.layout.min_height is Some(Px(_) | Percent(_)) ||
                style.layout.max_height is Some(Px(_) | Percent(_))
              ) => {
              let size = image.get().size()
              { ..layout_style, aspect_ratio: Some(size.width / size.height), }
            }
            _ => layout_style
          }
          @crater_node.Node::with_measure(
            "element",
            layout_style,
            crater_measure(measured),
            text?=match layout {
              Text => reactivity.text_value.map(value => value.get())
              _ => None
            },
          )
        }
        None => @crater_node.Node::new("element", layout_style, [])
      }
    },
    painter,
    events,
    reactivity,
    children: Ref([]),
  })
}

///|
fn crater_measure(measure : Measure) -> @crater_core.MeasureFunc {
  {
    func: fn(width, height) {
      let size = measure(width, height)
      {
        min_width: size.min_width,
        max_width: size.max_width,
        min_height: size.min_height,
        max_height: size.max_height,
      }
    },
  }
}

///|
/// Group descendant focus targets into one Tab stop. Arrow navigation uses the
/// same enabled descendants; the preferred entry is a node ID, not an index.
pub fn View::focus_group(self : View, preferred_entry : () -> Int32?) -> View {
  view_from_node({
    ..self.node,
    events: {
      ..self.node.events,
      focus_entry: Some(scoped_callback(preferred_entry)),
    },
  })
}
