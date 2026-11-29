///|
/// Create a Skia CPU renderer using memory provided by the backend's surface.
pub fn raster_renderer(
  factory : &@backend.SurfaceFactory,
) -> &@backend.Renderer raise {
  let target = factory.raster()
  let painter = Renderer()
  RasterFrame::{ painter, target, cache: FrameCache(), }
}

///|
priv struct RasterFrame {
  painter : Renderer
  target : &@backend.RasterSurface
  cache : FrameCache
}

///|
impl @backend.Renderer for RasterFrame with fn surface(self) {
  self.target
}

///|
impl @backend.Renderer for RasterFrame with fn text_layout_system(self) {
  self.painter.text_layout_system()
}

///|
impl @backend.Renderer for RasterFrame with fn render(
  self,
  root,
  width,
  height,
  scale,
  clear,
) {
  errdefer self.cache.invalidate()
  let scene = root.record_scene(
    size=@foundation.Size(
      width=width.to_double() / scale,
      height=height.to_double() / scale,
    ),
    clear~,
  )
  guard !root.is_disposed() else { return }
  if self.cache.damage(scene, width, height, scale) is Some(region) {
    self.target.with_pixels(region, scale, target => {
      self.painter.render_scene(scene, target, region)
    })
  }
  if root.dirty() == Clean {
    self.cache.commit(scene, width, height, scale)
  } else {
    self.cache.invalidate()
  }
}

///|
impl @backend.Renderer for RasterFrame with fn invalidate(self) {
  self.cache.invalidate()
}

///|
impl @backend.Renderer for RasterFrame with fn dispose(self) {
  self.cache.invalidate()
  self.painter.dispose()
}

///|
impl @backend.Renderer for RasterFrame with fn name(_) {
  "Skia/CPU"
}

///|
/// Require OpenGL; report unsupported protocols or context initialization errors.
pub fn opengl_renderer(
  factory : &@backend.SurfaceFactory,
) -> &@backend.Renderer raise {
  let target = factory.opengl()
  target.make_current()
  let size = @backend.Surface::output_size(target)
  let info = target.framebuffer()
  let painter = GlRenderer(
    name => target.get_proc_address(name),
    width=size.width.max(1),
    height=size.height.max(1),
    framebuffer=info.id,
    samples=info.samples,
    stencil_bits=info.stencil_bits,
  )
  GlFrame::{ painter, target, }
}

///|
priv struct GlFrame {
  painter : GlRenderer
  target : &@backend.GlSurface
}

///|
impl @backend.Renderer for GlFrame with fn surface(self) {
  self.target
}

///|
impl @backend.Renderer for GlFrame with fn invalidate(self) {
  self.painter.invalidate()
}

///|
impl @backend.Renderer for GlFrame with fn text_layout_system(self) {
  self.painter.text_layout_system()
}

///|
impl @backend.Renderer for GlFrame with fn render(
  self,
  root,
  width,
  height,
  scale,
  clear,
) {
  self.target.make_current()
  ignore(self.painter.resize(width, height))
  self.painter.render(root, scale, clear)
}

///|
impl @backend.Renderer for GlFrame with fn dispose(self) {
  // If the native context is lost, abandon Skia before its resources are freed.
  self.target.make_current() catch {
    _ => {
      self.painter.abandon()
      return
    }
  }
  self.painter.dispose()
}

///|
impl @backend.Renderer for GlFrame with fn name(_) {
  "Skia/OpenGL"
}
