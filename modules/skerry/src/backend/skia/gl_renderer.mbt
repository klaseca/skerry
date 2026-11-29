///|
/// Skia Ganesh rendering into the current window's OpenGL framebuffer.
/// The host owns the native context and swaps buffers after render returns.
priv struct GlRenderer {
  renderer : Renderer
  context : @skia_lib.GlContext
  mut surface : @skia_lib.GlSurface
  mut width : Int32
  mut height : Int32
  samples : Int32
  stencil_bits : Int32
  framebuffer : UInt32
  retained : RetainedFrame
  mut disposed : Bool
}

///|
fn GlRenderer::GlRenderer(
  loader : (Bytes) -> FuncRef[() -> Unit],
  width~ : Int32,
  height~ : Int32,
  framebuffer~ : UInt32 = 0,
  samples~ : Int32 = 0,
  stencil_bits~ : Int32 = 8,
) -> GlRenderer raise {
  let context = @skia_lib.GlContext(loader~)
  errdefer context.dispose()
  let renderer = Renderer()
  errdefer renderer.dispose()
  let surface = context.surface(
    width~,
    height~,
    framebuffer~,
    samples~,
    stencil_bits~,
  )
  errdefer surface.dispose()
  let retained = RetainedFrame()
  retained.prepare(width, height, info => context.render_target(info))
  {
    renderer,
    context,
    surface,
    width,
    height,
    samples,
    stencil_bits,
    framebuffer,
    retained,
    disposed: false,
  }
}

///|
fn GlRenderer::text_layout_system(self : Self) -> @text.TextLayoutSystem {
  self.renderer.text_layout_system()
}

///|
/// Rewrap the window framebuffer when its physical pixel extent changes.
fn GlRenderer::resize(self : Self, width : Int32, height : Int32) -> Bool raise {
  guard !self.disposed else { raise @skia_lib.GlContextAbandoned }
  if width == self.width && height == self.height {
    return false
  }
  let surface = self.context.surface(
    width~,
    height~,
    samples=self.samples,
    stencil_bits=self.stencil_bits,
    framebuffer=self.framebuffer,
  )
  self.surface.dispose()
  self.surface = surface
  self.width = width
  self.height = height
  true
}

///|
fn GlRenderer::render(
  self : Self,
  root : @runtime.UiRoot,
  scale : Double,
  clear : @foundation.Color,
) -> Unit raise {
  guard !self.disposed else { raise @skia_lib.GlContextAbandoned }
  self.retained.prepare(self.width, self.height, info => {
    self.context.render_target(info)
  })
  self.retained.render(
    self.renderer,
    root,
    self.surface.canvas(),
    self.width,
    self.height,
    scale,
    clear,
  )
  self.context.flush()
}

///|
fn GlRenderer::invalidate(self : Self) -> Unit {
  self.retained.cache.invalidate()
}

///|
/// Dispose before the native OpenGL context, while it is still current.
fn GlRenderer::dispose(self : Self) -> Unit {
  guard !self.disposed else { return }
  self.disposed = true
  self.retained.dispose()
  self.renderer.dispose()
  self.surface.dispose()
  self.context.dispose()
}

///|
/// Terminal cleanup when the host can no longer make the GL context current.
fn GlRenderer::abandon(self : Self) -> Unit {
  guard !self.disposed else { return }
  self.context.abandon()
  self.dispose()
}
