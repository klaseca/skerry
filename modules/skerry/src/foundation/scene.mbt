///|
#derive(Eq)
priv enum DrawCommand {
  Clear(Color)
  FillRect(Rect, Color)
  StrokeRect(Rect, Color, Double)
  FillRoundedRect(RoundedRect, Color)
  StrokeRoundedRect(RoundedRect, Color, Double)
  Line(Point, Point, Color, Double)
  Text(TextRun)
  DrawImage(Image, ImagePlacement)
}

///|
#derive(Eq)
priv struct SceneClip {
  parent : SceneClip?
  depth : Int32
  rect : Rect
  effective : Rect
}

///|
#derive(Eq)
priv struct SceneCommand {
  command : DrawCommand
  clip : SceneClip?
  bounds : Rect
}

///|
/// Immutable drawing commands, without live views, callbacks or reactive owners.
/// Retain only the last successfully drawn scene when computing frame damage.
/// Images remain referenced until the scene is released.
pub struct Scene {
  priv commands : ReadOnlyArray[SceneCommand]
  priv recording_clip : SceneClip?
  size : Size
  images : ReadOnlyArray[Image]
}

///|
/// Records the same renderer protocol used by painters. Each command retains
/// its effective clip, so clip changes, overlays and custom painters take part
/// in damage computation without guessing their element's paint bounds.
pub struct SceneRecorder {
  priv size : Size
  priv mut commands : Array[SceneCommand]
  priv mut current_clip : SceneClip?
  priv mut images : @hashset.HashSet[Image]
}

///|
pub fn SceneRecorder::SceneRecorder(size : Size) -> SceneRecorder {
  { size, commands: [], current_clip: None, images: @hashset.HashSet([]), }
}

///|
/// Transfer recorded commands into a scene. Later recording cannot mutate it.
pub fn SceneRecorder::finish(self : SceneRecorder) -> Scene {
  let commands = self.commands
  self.commands = []
  let images = self.images.iter().to_array()
  self.images = @hashset.HashSet([])
  self.current_clip = None
  {
    commands: ReadOnlyArray::from_array(commands),
    recording_clip: None,
    size: self.size,
    images: ReadOnlyArray::from_array(images),
  }
}

///|
/// Capture and append a recording block. It retains drawing values and images,
/// never draw itself. Clip changes are isolated from subsequent recording.
/// draw must not finish/reset this recorder. Finish the complete scene normally.
pub fn SceneRecorder::record_fragment(
  self : SceneRecorder,
  draw : () -> Unit,
) -> Scene {
  let start = self.commands.length()
  let clip = self.current_clip
  draw()
  self.current_clip = clip
  let commands = ReadOnlyArray::from_array(self.commands[start:].to_owned())
  let mut images : @hashset.HashSet[Image]? = None
  for item in commands {
    if item.command is DrawImage(image, _) {
      match images {
        Some(images) => images.insert(image)
        None => images = Some(@hashset.HashSet([image]))
      }
    }
  }
  {
    commands,
    recording_clip: clip,
    size: self.size,
    images: ReadOnlyArray::from_array(
      match images {
        Some(images) => images.iter().to_array()
        None => []
      },
    ),
  }
}

///|
/// Append an existing recording block if its viewport and surrounding clips
/// match. False leaves the recorder unchanged; record a fresh block instead.
/// This path needs no drawing callback or per-command allocation.
pub fn SceneRecorder::reuse_fragment(
  self : SceneRecorder,
  previous : Scene,
) -> Bool {
  guard previous.size == self.size &&
    previous.recording_clip == self.current_clip else {
    return false
  }
  for command in previous.commands {
    self.commands.push(command)
  }
  for image in previous.images {
    self.images.insert(image)
  }
  true
}

///|
/// Conservative logical damage, including both old and new drawing bounds.
/// Equal commands at the start/end do not contribute. When command counts match,
/// unchanged positions between edits are excluded too. Text uses its effective
/// clip because glyphs can extend beyond their layout frame. No layout or paint
/// callback is evaluated here. A size change invalidates the whole viewport.
pub fn Scene::damage(self : Scene, previous : Scene) -> Rect? {
  if self.size != previous.size {
    return Some(Rect::from_size(self.size))
  }
  let old = previous.commands
  let next = self.commands
  let mut first = 0
  while first < old.length() &&
        first < next.length() &&
        same_scene_command(old[first], next[first]) {
    first += 1
  }
  let mut old_end = old.length()
  let mut next_end = next.length()
  while old_end > first &&
        next_end > first &&
        same_scene_command(old[old_end - 1], next[next_end - 1]) {
    old_end -= 1
    next_end -= 1
  }
  let mut result : Rect? = None
  if old.length() == next.length() {
    for index in first..<old_end {
      if !same_scene_command(old[index], next[index]) {
        result = scene_union(result, old[index].bounds)
        result = scene_union(result, next[index].bounds)
      }
    }
    return result
  }
  for index in first..<old_end {
    result = scene_union(result, old[index].bounds)
  }
  for index in first..<next_end {
    result = scene_union(result, next[index].bounds)
  }
  result
}

///|
fn same_scene_command(before : SceneCommand, after : SceneCommand) -> Bool {
  physical_equal(before, after) || before == after
}

///|
/// Reconstruct the requested region in ordinary drawing order. The target must
/// preserve pixels outside it. Replaying includes the recorded clear and every
/// intersecting layer, so alpha is not accumulated over the previous frame.
/// Renderers round damage outward to physical pixels before calling this.
/// To reconstruct write-only memory, record an initial clear, as
/// `UiRoot::record_scene` does; replay does not insert a background itself.
/// Shared clip prefixes stay installed between commands. The caller's clip
/// stack is restored before returning, including for a partial replay.
pub fn Scene::replay(
  self : Scene,
  renderer : &SceneRenderer,
  region? : Rect,
  fringe~ : Double = 1.0,
) -> Unit {
  let region = region
    .unwrap_or(Rect::from_size(self.size))
    .intersect(Rect::from_size(self.size))
  guard !region.is_empty() else { return }
  renderer.push_clip(region)
  let mut current_clip : SceneClip? = None
  for item in self.commands {
    if scene_inflate(item.bounds, fringe).intersect(region).is_empty() {
      continue
    }
    scene_switch_clips(current_clip, item.clip, renderer)
    current_clip = item.clip
    match item.command {
      Clear(color) => renderer.clear(color)
      FillRect(rect, color) => renderer.fill_rect(rect, color)
      StrokeRect(rect, color, width) => renderer.stroke_rect(rect, color, width)
      FillRoundedRect(rect, color) => renderer.fill_rounded_rect(rect, color)
      StrokeRoundedRect(rect, color, width) =>
        renderer.stroke_rounded_rect(rect, color, width)
      Line(start, end, color, width) =>
        renderer.draw_line(start, end, color, width)
      Text(run) => renderer.draw_text(run)
      DrawImage(image, placement) => renderer.draw_image(image, placement)
    }
  }
  scene_switch_clips(current_clip, None, renderer)
  renderer.pop_clip()
}

///|
// Keep the shared prefix installed, including when a sibling recreated the
// same clip sequence. Never replace the sequence with its effective rectangle:
// repeated antialiased clips can have different device-pixel coverage.
fn scene_switch_clips(
  before : SceneClip?,
  after : SceneClip?,
  renderer : &SceneRenderer,
) -> Unit {
  match (before, after) {
    (None, None) => ()
    (Some(before), Some(after)) => {
      if physical_equal(before, after) || before == after {
        return
      }
      if before.depth > after.depth {
        renderer.pop_clip()
        scene_switch_clips(before.parent, Some(after), renderer)
      } else if before.depth < after.depth {
        scene_switch_clips(Some(before), after.parent, renderer)
        renderer.push_clip(after.rect)
      } else {
        renderer.pop_clip()
        scene_switch_clips(before.parent, after.parent, renderer)
        renderer.push_clip(after.rect)
      }
    }
    (Some(before), None) => {
      renderer.pop_clip()
      scene_switch_clips(before.parent, None, renderer)
    }
    (None, Some(after)) => {
      scene_switch_clips(None, after.parent, renderer)
      renderer.push_clip(after.rect)
    }
  }
}

///|
fn SceneRecorder::clip(self : SceneRecorder) -> Rect {
  self.current_clip
  .map(clip => clip.effective)
  .unwrap_or(Rect::from_size(self.size))
}

///|
fn SceneRecorder::conservative_clip(self : SceneRecorder) -> Rect {
  let clip = self.clip()
  // Geometrically disjoint antialiased clips can cover the same device pixel.
  if clip.is_empty() {
    Rect::from_size(self.size)
  } else {
    clip
  }
}

///|
fn SceneRecorder::record(
  self : SceneRecorder,
  command : DrawCommand,
  bounds : Rect,
) -> Unit {
  let clip = self.clip()
  let bounds = if scene_finite_rect(bounds) {
    let intersection = bounds.intersect(clip)
    // Do not discard draws solely by geometric clip intersection. Device-pixel
    // coverage can overlap at fractional edges; replay applies the pixel fringe.
    if intersection.is_empty() {
      bounds
    } else {
      intersection
    }
  } else {
    self.conservative_clip()
  }
  if !bounds.is_empty() {
    self.commands.push({ command, clip: self.current_clip, bounds, })
  }
}

///|
fn scene_finite_rect(rect : Rect) -> Bool {
  rect.origin.x.is_finite() &&
  rect.origin.y.is_finite() &&
  rect.size.width.is_finite() &&
  rect.size.height.is_finite()
}

///|
fn scene_inflate(rect : Rect, amount : Double) -> Rect {
  Rect(
    x=rect.origin.x - amount,
    y=rect.origin.y - amount,
    width=rect.size.width + amount * 2.0,
    height=rect.size.height + amount * 2.0,
  )
}

///|
fn scene_union(previous : Rect?, rect : Rect) -> Rect? {
  guard !rect.is_empty() else { return previous }
  match previous {
    None => Some(rect)
    Some(old) => {
      let x = old.origin.x.min(rect.origin.x)
      let y = old.origin.y.min(rect.origin.y)
      Some(
        Rect(
          x~,
          y~,
          width=(old.origin.x + old.size.width).max(
              rect.origin.x + rect.size.width,
            ) -
            x,
          height=(old.origin.y + old.size.height).max(
              rect.origin.y + rect.size.height,
            ) -
            y,
        ),
      )
    }
  }
}

///|
pub impl SceneRenderer for SceneRecorder with fn clear(self, color) {
  self.record(Clear(color), self.conservative_clip())
}

///|
pub impl SceneRenderer for SceneRecorder with fn fill_rect(self, rect, color) {
  self.record(FillRect(rect, color), rect)
}

///|
pub impl SceneRenderer for SceneRecorder with fn stroke_rect(
  self,
  rect,
  color,
  width,
) {
  self.record(
    StrokeRect(rect, color, width),
    if width == 0.0 {
      // Hairline thickness is one device pixel, independent of logical scale.
      self.conservative_clip()
    } else {
      scene_inflate(rect, width.abs() * 0.5)
    },
  )
}

///|
pub impl SceneRenderer for SceneRecorder with fn fill_rounded_rect(
  self,
  rect,
  color,
) {
  self.record(FillRoundedRect(rect, color), rect.rect)
}

///|
pub impl SceneRenderer for SceneRecorder with fn stroke_rounded_rect(
  self,
  rect,
  color,
  width,
) {
  self.record(
    StrokeRoundedRect(rect, color, width),
    if width == 0.0 {
      self.conservative_clip()
    } else {
      scene_inflate(rect.rect, width.abs() * 0.5)
    },
  )
}

///|
pub impl SceneRenderer for SceneRecorder with fn draw_line(
  self,
  start,
  end,
  color,
  width,
) {
  let rect = Rect(
    x=start.x.min(end.x),
    y=start.y.min(end.y),
    width=(end.x - start.x).abs(),
    height=(end.y - start.y).abs(),
  )
  self.record(
    Line(start, end, color, width),
    scene_inflate(rect, width.abs() * 0.5),
  )
}

///|
pub impl SceneRenderer for SceneRecorder with fn draw_text(self, run) {
  self.record(Text(run), self.conservative_clip())
}

///|
pub impl SceneRenderer for SceneRecorder with fn draw_image(
  self,
  image,
  placement,
) {
  if !placement.destination.is_empty() {
    self.images.insert(image)
  }
  self.record(DrawImage(image, placement), placement.destination)
}

///|
pub impl SceneRenderer for SceneRecorder with fn push_clip(self, rect) {
  self.current_clip = Some({
    parent: self.current_clip,
    depth: self.current_clip.map(clip => clip.depth).unwrap_or(0) + 1,
    rect,
    effective: self.clip().intersect(rect),
  })
}

///|
pub impl SceneRenderer for SceneRecorder with fn pop_clip(self) {
  self.current_clip = self.current_clip.bind(clip => clip.parent)
}
