///|
// A single GPU surface preserves scene pixels independently of native buffer
// rotation. Only the final texture composition covers the whole window.
priv struct RetainedFrame {
  cache : FrameCache
  mut surface : @skia_lib.Surface?
}

///|
fn RetainedFrame::RetainedFrame() -> RetainedFrame {
  { cache: FrameCache(), surface: None, }
}

///|
fn RetainedFrame::prepare(
  self : RetainedFrame,
  width : Int32,
  height : Int32,
  create : (@skia_lib.ImageInfo) -> @skia_lib.Surface raise,
) -> Unit raise {
  if self.surface is Some(surface) &&
    surface.width() == width &&
    surface.height() == height {
    return
  }
  // The renderer chooses its cache format. The Skia binding accepts arbitrary
  // ImageInfo and does not impose this UI-specific storage policy.
  let surface = create(
    @skia_lib.ImageInfo(
      width~,
      height~,
      color_type=@skia_sys.RGBA_8888_SK_COLORTYPE,
    ),
  )
  if self.surface is Some(old) {
    old.dispose()
  }
  self.surface = Some(surface)
  self.cache.invalidate()
}

///|
fn RetainedFrame::render(
  self : RetainedFrame,
  painter : Renderer,
  root : @runtime.UiRoot,
  destination : @skia_lib.Canvas,
  width : Int32,
  height : Int32,
  scale : Double,
  clear : @foundation.Color,
) -> Unit raise {
  errdefer self.cache.invalidate()
  let scene = root.record_scene(
    size=@foundation.Size(
      width=width.to_double() / scale,
      height=height.to_double() / scale,
    ),
    clear~,
  )
  guard !root.is_disposed() else { return }
  let surface = self.surface.unwrap()
  if self.cache.damage(scene, width, height, scale) is Some(region) {
    let canvas = surface.canvas()
    ignore(canvas.save())
    defer canvas.restore()
    canvas.scale(Float::from_double(scale), Float::from_double(scale))
    painter.draw(
      canvas,
      renderer => {
        scene.replay(
          renderer,
          region=logical_damage(region, scale),
          fringe=1.0 / scale,
        )
      },
      scene~,
    )
  }
  // Native back buffers may contain discarded pixels. Overwrite their full
  // extent even when the preserved scene changed only around the caret.
  destination.clear(@skia_lib.Color(a=0, r=0, g=0, b=0))
  painter.paint.set_style(Fill)
  painter.paint.set_color(@skia_lib.Color(a=255, r=255, g=255, b=255))
  // Surface::draw lets Ganesh reuse the texture without a cached image snapshot
  // that could force a full copy on the following partial update.
  surface.draw(destination, painter.paint)
  if root.dirty() == Clean {
    self.cache.commit(scene, width, height, scale)
  } else {
    self.cache.invalidate()
  }
}

///|
fn RetainedFrame::dispose(self : RetainedFrame) -> Unit {
  self.cache.invalidate()
  let surface = self.surface
  self.surface = None
  if surface is Some(surface) {
    surface.dispose()
  }
}
