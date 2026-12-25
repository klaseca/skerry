///|
pub struct PaintContext {
  foreground : InheritedText
  priv active_choice : SemanticRole?
  priv focus_ring : Int32?
  priv clipped : Bool
  priv standalone : Map[Int32, SemanticValues]?
  selected : Bool
  renderer : &@foundation.SceneRenderer
  text_layout_system : @text.TextLayoutSystem
  focused : Bool
  state : @foundation.ControlState
  theme : @style.Theme
  font : @foundation.FontSpec
  padding : @foundation.Insets
  styles : ReadOnlyArray[@style.StyleDeclaration]
}

///|
/// Drawing callback for one element. Recorded rendering can reuse its commands
/// when paint inputs have not changed. Track external state with Reactivity::paint
/// or invalidate through MountContext; use UiRoot::mark_paint_dirty for manual state.
/// Lifecycle work belongs in Reactivity, rather than relying on every-frame calls.
struct Painter {
  uses_selection : Bool
  paint : (PaintContext, @foundation.Rect) -> Unit
  // Explicit pure metadata resolvers are separate from drawing callbacks.
  // Diagnostics never invoke paint or read a component's live state.
  computed_style : ((ComputedStyleContext) -> @diagnostics.ComputedStyle)?
}

///|
fn PaintContext::PaintContext(
  renderer : &@foundation.SceneRenderer,
  standalone~ : Map[Int32, SemanticValues]?,
  focus_ring~ : Int32?,
  text_layout_system~ : @text.TextLayoutSystem,
  theme~ : @style.Theme,
) -> PaintContext {
  {
    renderer,
    standalone,
    active_choice: None,
    foreground: Default::default(),
    focus_ring,
    clipped: false,
    selected: false,
    text_layout_system,
    theme,
    font: theme.font,
    padding: @foundation.Insets::all(0.0),
    styles: ReadOnlyArray::from_array([]),
    focused: false,
    state: ControlState(),
  }
}

///|
fn PaintContext::with_state(
  self : PaintContext,
  state : @foundation.ControlState,
) -> PaintContext {
  { ..self, focused: state.focused, state, }
}

///|
pub fn PaintContext::fill_box(
  self : PaintContext,
  frame : @foundation.Rect,
  color : @foundation.Color,
  radius : Double,
) -> Unit {
  if radius <= 0.0 {
    self.renderer.fill_rect(frame, color)
  } else {
    self.renderer.fill_rounded_rect(RoundedRect(rect=frame, radius~), color)
  }
}

///|
pub fn PaintContext::draw_text(
  self : PaintContext,
  text : String,
  frame : @foundation.Rect,
  font : @foundation.FontSpec,
  color : @foundation.Color,
  align : @foundation.TextAlign,
  baseline~ : Double = font.point_size() * 0.8,
) -> Unit {
  let layout = self.text_layout_system.layout(TextLayoutInput(text~, font~))
  self.draw_text_layout(
    layout,
    Rect(
      x=frame.origin.x,
      y=frame.origin.y + baseline - layout.baseline,
      width=frame.size.width,
      height=frame.size.height,
    ),
    font,
    color,
    align,
  )
}

///|
pub fn PaintContext::draw_text_block(
  self : PaintContext,
  text : String,
  frame : @foundation.Rect,
  font : @foundation.FontSpec,
  color : @foundation.Color,
  align : @foundation.TextAlign,
  center_vertical~ : Bool = false,
) -> Unit {
  let layout = self.text_layout_system.layout(
    TextLayoutInput(text~, font~, max_width=Some(frame.size.width)),
  )
  self.draw_text_layout(layout, frame, font, color, align, center_vertical~)
}

///|
/// Draw an already measured snapshot. Alignment and line placement are resolved
/// before recording; scene replay never invokes the text engine.
pub fn PaintContext::draw_text_layout(
  self : PaintContext,
  layout : @text.TextLayoutResult,
  frame : @foundation.Rect,
  font : @foundation.FontSpec,
  color : @foundation.Color,
  align : @foundation.TextAlign,
  center_vertical~ : Bool = false,
) -> Unit {
  let y_offset = if center_vertical && frame.size.height > layout.size.height {
    (frame.size.height - layout.size.height) * 0.5
  } else {
    0.0
  }
  for line in layout.lines {
    self.renderer.draw_text({
      text: line.text,
      frame: Rect(
        x=aligned_line_x(frame, line, align),
        y=frame.origin.y + y_offset + line.y,
        width=line.width,
        height=line.height,
      ),
      font,
      color,
      baseline: line.baseline,
    })
  }
}

///|
pub fn Painter::empty() -> Painter {
  {
    uses_selection: false,
    paint: fn(_context, _frame) { () },
    computed_style: Some(fn(_) { @diagnostics.ComputedStyle() }),
  }
}

///|
pub fn Painter::Painter(
  paint : (PaintContext, @foundation.Rect) -> Unit,
) -> Painter {
  { paint, computed_style: None, uses_selection: false, }
}

///|
/// Read the applied choice state through context.selected on a checkbox,
/// radio or a decorative descendant.
/// Later role overrides affect diagnostics only.
pub fn Painter::with_selection(self : Painter) -> Painter {
  { ..self, uses_selection: true, }
}

///|
let default_focus_appearance : @style.Appearance = @style.Appearance().outline(
  @style.accent_token,
)

///|
/// Apply the default keyboard focus cue before local appearance overrides.
pub fn apply_focus_ring(
  base : @diagnostics.ComputedStyle,
  state : @foundation.ControlState,
  theme : @style.Theme,
) -> @diagnostics.ComputedStyle {
  if state.focus_visible && !state.disabled {
    apply_appearance(base, Some(default_focus_appearance), theme~)
  } else {
    base
  }
}

///|
pub fn resolve_box_style(
  state : @foundation.ControlState,
  theme : @style.Theme,
  layers : ReadOnlyArray[@style.StyleDeclaration],
  surface~ : Bool = false,
) -> @diagnostics.ComputedStyle {
  let palette = {
    ..resolve_plain_style(
      layers,
      state,
      apply_focus_ring(
        @diagnostics.ComputedStyle(
          background?=if surface {
            Some(theme.resolve(@style.surface_token))
          } else {
            None
          },
        ),
        state,
        theme,
      ),
      theme~,
    ),
    color: None,
    align: None,
  }
  let paints_surface = palette.background is Some(_) ||
    (
      palette.stroke_color is Some(_) &&
      palette.stroke_width is Some(width) &&
      width > 0.0
    ) ||
    (
      palette.outline_color is Some(_) &&
      palette.outline_width is Some(width) &&
      width > 0.0
    )
  {
    ..palette,
    radius: if paints_surface {
      Some(palette.radius.unwrap_or(0.0))
    } else {
      None
    },
  }
}

///|
pub fn box_painter(surface~ : Bool = false) -> Painter {
  Painter(fn(context, frame) {
    let palette = resolve_box_style(
      context.state,
      context.theme,
      context.styles,
      surface~,
    )
    if palette.background is Some(color) {
      context.fill_box(frame, color, palette.radius.unwrap())
    }
    context.stroke_appearance(frame, palette.radius.unwrap_or(0.0), palette)
  }).with_computed_style(fn(context) {
    resolve_box_style(context.state, context.theme, context.styles, surface~)
  })
}

///|
fn aligned_line_x(
  frame : @foundation.Rect,
  line : @text.TextLayoutLine,
  align : @foundation.TextAlign,
) -> Double {
  match align {
    TextStart => frame.origin.x + line.x
    TextCenter => frame.origin.x + (frame.size.width - line.width) * 0.5
    TextEnd => frame.origin.x + frame.size.width - line.width
  }
}
