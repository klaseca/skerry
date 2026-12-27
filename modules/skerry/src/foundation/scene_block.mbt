///|
priv enum SceneContent {
  Commands(ReadOnlyArray[SceneCommand])
  Group(ReadOnlyArray[SceneBlock])
}

///|
/// Immutable, composable drawing storage. Nested blocks share commands and
/// image resources without flattening or retaining recording callbacks.
/// Use SceneRecorder::record_fragment/reuse_fragment to build retained display lists.
struct SceneBlock {
  identity : Int32
  content : SceneContent
  bounds : Rect?
  has_images : Bool
  size : Size
  recording_clip : SceneClip?
}

///|
// Used only for hashing shared resource walks; equality uses object identity.
let next_scene_block_identity : Ref[Int32] = Ref(0)

///|
fn scene_block_identity() -> Int32 {
  let identity = next_scene_block_identity.val
  next_scene_block_identity.val += 1
  identity
}

///|
impl Eq for SceneBlock with fn equal(self, other) {
  physical_equal(self, other)
}

///|
impl Hash for SceneBlock with fn hash_combine(self, hasher) {
  hasher.combine(self.identity)
}

///|
fn scene_group(
  children : Array[SceneBlock],
  size : Size,
  clip : SceneClip?,
) -> SceneBlock {
  let mut bounds = None
  let mut has_images = false
  for child in children {
    if child.bounds is Some(rect) {
      bounds = scene_union(bounds, rect)
    }
    has_images = has_images || child.has_images
  }
  {
    identity: scene_block_identity(),
    content: Group(ReadOnlyArray::from_array(children)),
    bounds,
    has_images,
    size,
    recording_clip: clip,
  }
}

///|
fn SceneRecorder::flush_commands(self : SceneRecorder) -> Unit {
  guard !self.commands.is_empty() else { return }
  let commands = self.commands
  self.commands = []
  let mut bounds = None
  let mut has_images = false
  for item in commands {
    bounds = scene_union(bounds, item.bounds)
    has_images = has_images ||
      (match item.command {
        DrawImage(_, _) => true
        Opacity(_, child) => child.has_images
        _ => false
      })
  }
  self.blocks.push({
    identity: scene_block_identity(),
    content: Commands(ReadOnlyArray::from_array(commands)),
    bounds,
    has_images,
    size: self.size,
    recording_clip: None,
  })
}

///|
/// Capture and append a block, isolating clip changes. Nested blocks keep their
/// own storage; a parent retains references instead of copying descendants.
/// Do not finish/reset the recorder inside draw. The callback is not retained.
pub fn SceneRecorder::record_fragment(
  self : SceneRecorder,
  draw : () -> Unit,
) -> SceneBlock {
  let block = self.capture(draw)
  self.blocks.push(block)
  block
}

///|
fn SceneRecorder::capture(
  self : SceneRecorder,
  draw : () -> Unit,
) -> SceneBlock {
  self.flush_commands()
  let parent = self.blocks
  self.blocks = []
  let clip = self.current_clip
  draw()
  self.flush_commands()
  let block = scene_group(self.blocks, self.size, clip)
  self.blocks = parent
  self.current_clip = clip
  block
}

///|
/// Append shared storage in constant time when viewport and clip sequence match.
/// A mismatch returns false without changing the recorder.
pub fn SceneRecorder::reuse_fragment(
  self : SceneRecorder,
  block : SceneBlock,
) -> Bool {
  guard block.size == self.size && block.recording_clip == self.current_clip else {
    return false
  }
  self.flush_commands()
  self.blocks.push(block)
  true
}

///|
fn SceneBlock::scene(self : SceneBlock) -> Scene {
  if !self.has_images {
    return {
      block: self,
      size: self.size,
      images: ReadOnlyArray::from_array([]),
    }
  }
  let images = @hashset.HashSet([])
  self.collect_images(images, @hashset.HashSet([]))
  {
    block: self,
    size: self.size,
    images: ReadOnlyArray::from_iter(images.iter()),
  }
}

///|
fn SceneBlock::collect_images(
  self : SceneBlock,
  images : @hashset.HashSet[Image],
  visited : @hashset.HashSet[SceneBlock],
) -> Unit {
  guard self.has_images && !visited.contains(self) else { return }
  visited.insert(self)
  match self.content {
    Group(children) =>
      for child in children {
        child.collect_images(images, visited)
      }
    Commands(commands) =>
      for item in commands {
        match item.command {
          DrawImage(image, _) => images.insert(image)
          Opacity(_, child) => child.collect_images(images, visited)
          _ => ()
        }
      }
  }
}

///|
fn SceneBlock::collect_commands(
  self : SceneBlock,
  result : Array[SceneCommand],
) -> Unit {
  match self.content {
    Group(children) =>
      for child in children {
        child.collect_commands(result)
      }
    Commands(commands) =>
      for command in commands {
        result.push(command)
      }
  }
}
