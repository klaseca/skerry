///|
/// Shared builder state. Component IDs are allocated only when a view is built.
#derive(Default)
struct ViewProperties {
  accessible_name : &@value.StringValue?
  annotations : Annotation?
  translation : @foundation.Point?
  clipped : Bool
  events : Interaction?
  disabled : &@value.BoolValue?
}

///|
/// Separate the disabled binding from properties applied to a component's body.
pub fn ViewProperties::split_disabled(
  self : ViewProperties,
) -> (&@value.BoolValue?, ViewProperties) {
  (self.disabled, { ..self, disabled: None, })
}

///|
/// Preserve the order of debug labels relative to component boundaries.
priv struct Annotation {
  component : String?
  name : String?
  source : @diagnostics.SourceLocation?
  inner : Annotation?
}

///|
pub(open) trait Element {
  fn properties(Self) -> ViewProperties
  fn with_properties(Self, ViewProperties) -> Self
  fn accessible_name(Self, &@value.StringValue) -> Self = _
  fn disabled(Self, &@value.BoolValue) -> Self = _
  fn debug(Self, name? : String, source? : @diagnostics.SourceLocation) -> Self = _
  fn component(Self, String) -> Self = _
  fn clip(Self) -> Self = _
  fn translated(Self, @foundation.Point) -> Self = _
}

///|
/// Naming an element does not make it interactive or assign a role.
impl Element with fn accessible_name(self, name) {
  self.with_properties({ ..self.properties(), accessible_name: Some(name), })
}

///|
impl Element with fn disabled(self, value) {
  self.with_properties(self.properties().disabled(value))
}

///|
pub fn ViewProperties::disabled(
  self : ViewProperties,
  value : &@value.BoolValue,
) -> ViewProperties {
  { ..self, disabled: Some(value), }
}

///|
impl Element with fn debug(self, name?, source?) {
  guard name is Some(_) || source is Some(_) else { return self }
  let props = self.properties()
  let current = props.annotations.unwrap_or({
    component: None,
    name: None,
    source: None,
    inner: None,
  })
  let level = {
    ..current,
    name: if name is Some(_) {
      name
    } else {
      current.name
    },
    source: if source is Some(_) {
      source
    } else {
      current.source
    },
  }
  self.with_properties({ ..props, annotations: Some(level), })
}

///|
impl Element with fn component(self, name) {
  let props = self.properties()
  self.with_properties({
    ..props,
    annotations: Some({
      component: Some(name),
      name: None,
      source: None,
      inner: props.annotations,
    }),
  })
}

///|
impl Element with fn clip(self) {
  self.with_properties({ ..self.properties(), clipped: true, })
}

///|
impl Element with fn translated(self, offset) {
  self.with_properties({ ..self.properties(), translation: Some(offset), })
}

///|
fn ViewProperties::interaction(self : ViewProperties) -> Interaction {
  self.events.unwrap_or_else(fn() { Default::default() })
}

///|
fn annotate(
  metadata : DebugMetadata,
  annotation : Annotation?,
) -> DebugMetadata {
  guard annotation is Some(level) else { return metadata }
  let metadata = match level.component {
    Some(name) => annotate(metadata, level.inner).component(name)
    None => metadata
  }
  if level.name is None && level.source is None {
    metadata
  } else {
    metadata.debug(level.name, level.source)
  }
}

///|
/// Apply shared state without adding a node. Configured event handlers
/// make the root interactive. Use apply_interactive for a default action.
pub fn ViewProperties::apply(self : ViewProperties, view : View) -> View {
  if self.events is Some(_) {
    self.apply_interactive(view)
  } else {
    self.apply_properties(view)
  }
}

///|
fn ViewProperties::apply_properties(self : ViewProperties, view : View) -> View {
  guard self.accessible_name is Some(_) ||
    self.annotations is Some(_) ||
    self.translation is Some(_) ||
    self.disabled is Some(_) ||
    self.clipped else {
    return view
  }
  let node = view.node
  let metadata = match self.annotations {
    None => node.metadata
    Some(_) => Some(annotate(node.debug_metadata(), self.annotations))
  }
  let geometry = if self.clipped || self.translation is Some(_) {
    let current = node.current_geometry()
    Some({
      ..current,
      translation: self.translation.unwrap_or(current.translation),
      clip_frame: self.clipped || current.clip_frame,
    })
  } else {
    node.geometry
  }
  let events = match self.disabled {
    None => node.events
    Some(value) => {
      let outer = value.to_binding()
      let disabled = match node.events.disabled {
        None => outer
        Some(inner) => combine_disabled(outer, inner)
      }
      { ..node.events, disabled: Some(disabled), }
    }
  }
  let semantics = match self.accessible_name {
    Some(value) => Some(node.named(value))
    None => node.semantics
  }
  view_from_node({ ..node, metadata, geometry, events, semantics, })
}

///|
fn combine_disabled(
  outer : @reactive.Binding[Bool],
  inner : @reactive.Binding[Bool],
) -> @reactive.Binding[Bool] {
  match (outer.constant_value(), inner.constant_value()) {
    (Some(true), _) | (_, Some(false)) => outer
    (Some(false), _) | (_, Some(true)) => inner
    (None, None) => @reactive.bind(fn() { outer.get() || inner.get() })
  }
}
