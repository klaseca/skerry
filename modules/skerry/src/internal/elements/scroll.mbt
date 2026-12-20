///|
/// A bounded viewport containing one scrollable child. Root host sizing or BoxStyle
/// supplies the viewport size. Positive offset moves content toward the start.
/// An optional signal lets the application control the requested offset; actual
/// offsets are clamped per mounted viewport without modifying the signal in paint.
/// Scroll changes request paint and retain cached layout. An overlay scrollbar
/// appears when content overflows; scrollbar=false hides it. Unhandled keyboard
/// navigation scrolls its viewport, and Tab reveals newly focused children.
/// scrollbar_style configures thickness and the separate track/thumb appearance.
/// When omitted, its colors follow the root palette. An explicit style is a
/// complete value and keeps its colors across theme changes.
/// scrollbar_gutter reserves a stable strip for the track, including when the
/// content fits. It reduces layout/child clipping instead of covering content.
/// Padding separates content from the track; the track stays at the outer
/// right/bottom edge and retains the padding at its ends along the scroll axis.
/// Focus outlines may use that padding. Clipping excludes the gutter and keeps
/// fixed padding along an overflowing scroll axis; fitting content can paint
/// decorations within the padding box.
///
/// ```mbt check
/// test {
///   let offset = @reactive.signal(0.0)
///   let system = @text.TextLayoutSystem::from_metrics(
///     TextMetricsProvider(measure=fn(_) {
///       TextMetrics(width=0.0, line_height=10.0, baseline=8.0, caret_positions=[])
///     }),
///   )
///   let root = @runtime.mount(
///     fn() {
///       @elements.scroll_view(
///         @elements.column([
///           @elements.fill_box(30.0),
///           @elements.fill_box(30.0),
///           @elements.fill_box(30.0),
///         ]),
///         offset~,
///       )
///     },
///     text_layout_system=system,
///   )
///   defer root.dispose()
///   assert_true(
///     root.scroll_at(
///       size=Size(width=60.0, height=50.0),
///       point=Point(x=5.0, y=5.0),
///       delta=Point(x=0.0, y=100.0),
///     ),
///   )
///   assert_eq(offset.get(), 40.0)
/// }
/// ```
pub fn scroll_view(
  child : @view.View,
  axis~ : @foundation.Axis = Vertical,
  offset? : @reactive.Signal[Double],
  style? : @style.BoxStyle,
  disabled? : &@value.BoolValue,
  scrollbar~ : Bool = true,
  scrollbar_style? : @style.ScrollbarStyle,
  scrollbar_gutter~ : Bool = false,
) -> @view.View {
  let style = style.unwrap_or(@style.BoxStyle())
  let thickness = scrollbar_style.unwrap_or(ScrollbarStyle()).thickness
  let gutter = if scrollbar && scrollbar_gutter && thickness.is_finite() {
    thickness.max(0.0)
  } else {
    0.0
  }
  let offset = offset.unwrap_or(@reactive.signal(0.0))
  @view.viewport(
    child,
    style,
    { axis, offset, scrollbar, scrollbar_style, gutter, },
    component_name="ScrollView",
    events=@view.ElementEvents(disabled?),
  )
}
