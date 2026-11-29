///|
// One successful scene, independent of the number of native swap-chain buffers.
priv struct FrameCache {
  mut scene : @foundation.Scene?
  mut width : Int32
  mut height : Int32
  mut scale : Double
}

///|
fn FrameCache::FrameCache() -> FrameCache {
  { scene: None, width: 0, height: 0, scale: 1.0, }
}

///|
fn FrameCache::invalidate(self : FrameCache) -> Unit {
  self.scene = None
}

///|
fn FrameCache::damage(
  self : FrameCache,
  scene : @foundation.Scene,
  width : Int32,
  height : Int32,
  scale : Double,
) -> @backend.PixelRect? {
  let full : @backend.PixelRect = { x: 0, y: 0, width, height, }
  guard self.scene is Some(previous) &&
    self.width == width &&
    self.height == height &&
    self.scale == scale else {
    return Some(full)
  }
  guard scene.damage(previous) is Some(region) else { return None }
  if !region.origin.x.is_finite() ||
    !region.origin.y.is_finite() ||
    !region.size.width.is_finite() ||
    !region.size.height.is_finite() {
    return Some(full)
  }
  // A one-pixel fringe includes antialiasing and image filtering. Round in
  // physical space, so partial locks never cut through a device pixel.
  let x = (region.origin.x * scale)
    .floor()
    .max(1.0)
    .min(width.to_double())
    .to_int() -
    1
  let y = (region.origin.y * scale)
    .floor()
    .max(1.0)
    .min(height.to_double())
    .to_int() -
    1
  let right = ((region.origin.x + region.size.width) * scale)
    .ceil()
    .min((width - 1).to_double())
    .max(0.0)
    .to_int() +
    1
  let bottom = ((region.origin.y + region.size.height) * scale)
    .ceil()
    .min((height - 1).to_double())
    .max(0.0)
    .to_int() +
    1
  if right <= x || bottom <= y {
    None
  } else {
    Some({ x, y, width: right - x, height: bottom - y, })
  }
}

///|
fn FrameCache::commit(
  self : FrameCache,
  scene : @foundation.Scene,
  width : Int32,
  height : Int32,
  scale : Double,
) -> Unit {
  self.scene = Some(scene)
  self.width = width
  self.height = height
  self.scale = scale
}

///|
fn logical_damage(
  region : @backend.PixelRect,
  scale : Double,
) -> @foundation.Rect {
  @foundation.Rect(
    x=region.x.to_double() / scale,
    y=region.y.to_double() / scale,
    width=region.width.to_double() / scale,
    height=region.height.to_double() / scale,
  )
}
