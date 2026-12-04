///|
#external
pub type RasterMemory

///|
#derive(Debug, Eq)
pub(all) enum RasterFormat {
  Bgra8888Premultiplied
}

///|
pub extend RasterFormat with Debug::{to_repr}

///|
pub extend RasterFormat with Eq::{not_equal, equal}

///|
/// A writable raster buffer borrowed during `RasterSurface::with_pixels`.
/// Renderers must not retain `memory` after its callback returns.
/// Width/height and row_bytes describe the locked physical pixel region; x/y are
/// its origin in the full viewport. logical_size() always describes the whole
/// viewport, not the lock. Apply translation by (-x, -y) before scaling drawing.
pub struct RasterTarget {
  memory : RasterMemory
  width : Int32
  height : Int32
  row_bytes : Int32
  format : RasterFormat
  scale : Double
  x : Int32
  y : Int32
  viewport : PixelSize
}

///|
pub fn RasterTarget::RasterTarget(
  memory~ : RasterMemory,
  width~ : Int32,
  height~ : Int32,
  row_bytes~ : Int32,
  format~ : RasterFormat,
  scale~ : Double = 1.0,
  x~ : Int32 = 0,
  y~ : Int32 = 0,
  viewport? : PixelSize,
) -> RasterTarget raise RasterTargetError {
  guard scale > 0.0 && scale < @double.infinity else {
    raise InvalidRasterScale(scale~)
  }
  if width <= 0 ||
    height <= 0 ||
    width > @int.MAX_VALUE / 4 ||
    row_bytes < width * 4 {
    raise InvalidRasterTarget(width~, height~, row_bytes~)
  }
  let viewport = viewport.unwrap_or({ width, height, })
  guard viewport.width >= width &&
    viewport.height >= height &&
    x >= 0 &&
    y >= 0 &&
    x <= viewport.width - width &&
    y <= viewport.height - height else {
    raise InvalidRasterTarget(width~, height~, row_bytes~)
  }
  { memory, width, height, row_bytes, format, scale, x, y, viewport, }
}

///|
/// The viewport used by layout, input and diagnostic geometry.
pub fn RasterTarget::logical_size(self : Self) -> @foundation.Size {
  Size(
    width=self.viewport.width.to_double() / self.scale,
    height=self.viewport.height.to_double() / self.scale,
  )
}

///|
pub type AppBackend = (@runtime.App, RendererFactory, @text.TextLayoutFactory) -> Unit raise

///|
pub type RendererFactory = (&SurfaceFactory) -> &Renderer raise

///|
#derive(Debug, Eq)
pub(all) suberror RasterTargetError {
  InvalidRasterScale(scale~ : Double)
  InvalidRasterTarget(width~ : Int32, height~ : Int32, row_bytes~ : Int32)
}

///|
pub extend RasterTargetError with Debug::{to_repr}

///|
pub extend RasterTargetError with Eq::{not_equal, equal}
