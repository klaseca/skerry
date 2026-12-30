///|
priv struct FlexSpec {
  axis : @foundation.Axis
  spacing : Double
  fit_parent : Bool
  padding : @foundation.Insets
  frame : FrameSpec
  justify_content : @style.JustifyContent?
  align_items : @style.AlignItems?
}

///|
fn flex_spec(axis : @foundation.Axis, style : @style.FlexStyle) -> FlexSpec {
  {
    axis,
    justify_content: style.justify_content,
    align_items: style.align_items,
    spacing: style.spacing.unwrap_or(0.0),
    fit_parent: style.fit_parent.unwrap_or(false),
    padding: style.surface.layout.padding.unwrap_or(
      @foundation.Insets::all(0.0),
    ),
    frame: {
      width: style.surface.layout.width,
      height: style.surface.layout.height,
    },
  }
}

///|
/// A flex container arranges children along an axis. A stack places
/// each child at the same origin in paint order.
pub(all) enum ContainerLayout {
  Flex(@foundation.Axis)
  Stack
}

///|
/// Build a fixed group of children with a shared layout, style and event
/// boundary. For changing child lists use show or for_each.
pub fn[S : @style.StyleSpec] container(
  children : Array[View],
  layout~ : ContainerLayout,
  style~ : S,
  component_name~ : String = "Container",
  events~ : ElementEvents = ElementEvents(),
  painter? : Painter,
) -> View {
  let nodes = match layout {
    Flex(_) => children.map(child => child.node)
    Stack =>
      children.map(child => {
        child.node.with_crater(fn(text_layout_system, styles) {
          let crater = child.node.crater(text_layout_system, styles)
          with_node_style(crater, absolute_at_origin(crater.style))
        })
      })
  }
  view_from_node({
    id: next_ui_node_id(),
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
      let layout_style = match layout {
        Flex(axis) =>
          flex_style(
            flex_spec(axis, @style.FlexStyle::resolve(styles.declarations)),
          )
        Stack => stack_style(styles.style)
      }
      @crater_node.Node::new(
        "container",
        layout_style,
        nodes.map(node => node.crater(text_layout_system, styles)),
      )
    },
    painter: painter.unwrap_or_else(fn() {
      match layout {
        Flex(_) => flex_painter()
        Stack => box_painter()
      }
    }),
    events,
    reactivity: empty_reactivity(),
    children: Ref(nodes),
  })
}

///|
/// A dynamic description. Each build creates independent state in its parent's scope.
struct Fragment {
  create : () -> View
  props : ViewProperties
}

///|
fn Fragment::Fragment(create : () -> View) -> Fragment {
  { create, props: Default::default(), }
}

///|
pub impl Content for Fragment with fn build(self) {
  self.props.apply((self.create)())
}

///|
pub impl Element for Fragment with fn properties(self) {
  self.props
}

///|
pub impl Element for Fragment with fn with_properties(self, props) {
  { ..self, props, }
}

///|
pub extend Fragment with Element::{
  component,
  debug,
  disabled,
  accessible_name,
  translated,
  clip,
}

///|
pub extend Fragment with Content::{build}

///|
/// Sample the condition at build time. Keep the current branch while the
/// condition stays true. Hiding the branch disposes its instance.
pub fn[C : Content] show(condition : () -> Bool, render : () -> C) -> Fragment {
  Fragment(fn() { show_view(condition, fn() { render().build() }) })
}

///|
fn show_view(condition : () -> Bool, render : () -> View, id? : Int32) -> View {
  let state = {
    let scope = @reactive.Scope::new()
    let visible = scope.run(condition)
    let branch_scope = scope.child()
    let children = Ref(
      branch_scope.run(fn() { if visible { [render().node] } else { [] } }),
    )
    ShowState::{ scope, branch_scope, visible, children, }
  }
  let node = {
    id: match id {
      Some(id) => id
      None => next_ui_node_id()
    },
    lifecycle: NodeLifecycle(),
    component_name: "Show",
    styles: None,
    metadata: None,
    semantics: None,
    indicator_for: None,
    visual_selection: None,
    geometry: None,
    specified_style: Some(StyleDeclaration(@style.FlexStyle())),
    make_crater: fn(text_layout_system, styles) {
      fragment_layout(
        "dynamic-fragment",
        styles,
        state.children.val.map(node => node.crater(text_layout_system, styles)),
      )
    },
    painter: flex_painter(),
    events: ElementEvents(),
    reactivity: dynamic_children_reactivity(state, condition, render),
    children: state.children,
  }
  view_from_node(node)
}

///|
/// Render each keyed entry once, retaining its view when the key is reused.
/// Items are first sampled at build time. Each build owns its entries and scopes.
/// `render` receives a reactive getter for the entry's current value. Read it in
/// `text(bind(...))`, other reactive views, or callbacks to observe subsequent updates.
/// Prefer unique keys. Repeated keys are paired with previous entries in their
/// occurrence order; their state follows the occurrence rather than the payload.
/// Optional key_label formats diagnostic text once per new entry, untracked in
/// that entry's scope. Labels do not participate in reconciliation; reorder and
/// payload updates retain them. Snapshots never call the formatter.
pub fn[T, K : Eq, C : Content] for_each(
  items : () -> Array[T],
  key : (T) -> K,
  render : (() -> T) -> C,
  key_label? : (K) -> String,
) -> Fragment {
  let render = fn(item : () -> T) { render(item).build() }
  Fragment(fn() { keyed_view(items, key, render, key_label?) })
}

///|
fn[T, K : Eq] keyed_view(
  items : () -> Array[T],
  key : (T) -> K,
  render : (() -> T) -> View,
  key_label? : (K) -> String,
) -> View {
  let state = {
    let scope = @reactive.Scope::new()
    let entries = scope.run(fn() {
      items().map(item => keyed_child(item, key(item), render, key_label?))
    })
    KeyedChildrenState::{
      scope,
      entries,
      children: Ref(entries.map(entry => entry.node)),
    }
  }
  let node = {
    id: next_ui_node_id(),
    lifecycle: NodeLifecycle(),
    component_name: "ForEach",
    styles: None,
    metadata: None,
    semantics: None,
    indicator_for: None,
    visual_selection: None,
    geometry: None,
    specified_style: Some(StyleDeclaration(@style.FlexStyle())),
    make_crater: fn(text_layout_system, styles) {
      fragment_layout(
        "keyed-fragment",
        styles,
        state.children.val.map(node => node.crater(text_layout_system, styles)),
      )
    },
    painter: flex_painter(),
    events: ElementEvents(),
    reactivity: keyed_children_reactivity(state, items, key, render, key_label),
    children: state.children,
  }
  view_from_node(node)
}

///|
// A dynamic fragment with no in-flow children must not add its own gap.
fn fragment_layout(
  name : String,
  styles : StyleContext,
  children : Array[@crater_node.Node],
) -> @crater_node.Node {
  let style = flex_style(
    flex_spec(Vertical, @style.FlexStyle::resolve(styles.declarations)),
  )
  let layout = if children.iter().all(child => child.style.position is Absolute) {
    absolute_at_origin(style)
  } else {
    style
  }
  @crater_node.Node::new(name, layout, children)
}

///|
fn flex_painter() -> Painter {
  let painter = box_painter()
  let resolve = painter.computed_style.unwrap()
  painter.with_computed_style(fn(context) {
    let style = resolve(context)
    {
      ..style,
      spacing: Some(
        @style.FlexStyle::resolve(context.styles).spacing.unwrap_or(0.0),
      ),
    }
  })
}
