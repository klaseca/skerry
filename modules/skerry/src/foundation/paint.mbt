///|
#derive(Eq, Debug)
pub(all) struct Color {
  r : Double
  g : Double
  b : Double
  a : Double
}

///|
pub extend Color with Eq::{not_equal, equal}

///|
pub extend Color with Debug::{to_repr}

///|
#derive(Eq, Debug)
struct FontSpec {
  size : Double
}

///|
pub extend FontSpec with Eq::{not_equal, equal}

///|
pub extend FontSpec with Debug::{to_repr}

///|
#derive(Eq, Debug)
pub(all) enum TextAlign {
  TextStart
  TextCenter
  TextEnd
}

///|
pub extend TextAlign with Eq::{not_equal, equal}

///|
pub extend TextAlign with Debug::{to_repr}

///|
#derive(Eq, Debug)
pub(all) struct TextRun {
  /// A resolved line placement. Alignment and measurement are completed before
  /// recording; a SceneRenderer only draws at frame.origin + baseline.
  text : String
  frame : Rect
  baseline : Double
  font : FontSpec
  color : Color
}

///|
pub extend TextRun with Eq::{not_equal, equal}

///|
pub extend TextRun with Debug::{to_repr}

///|
#derive(Eq, Debug)
pub(all) struct RoundedRect {
  rect : Rect
  radius : Double
}

///|
pub extend RoundedRect with Eq::{not_equal, equal}

///|
pub extend RoundedRect with Debug::{to_repr}

///|
#derive(Eq, Debug)
pub(all) enum Brush {
  Solid(Color)
}

///|
pub extend Brush with Eq::{not_equal, equal}

///|
pub extend Brush with Debug::{to_repr}

///|
pub(open) trait SceneRenderer {
  /// Initialize the frame background. Ignore clears under reduced opacity.
  /// Painters should use fill_rect for backgrounds that blend with other draws.
  fn clear(Self, Color) -> Unit
  fn fill_rect(Self, Rect, Color) -> Unit
  fn stroke_rect(Self, Rect, Color, Double) -> Unit
  fn fill_rounded_rect(Self, RoundedRect, Color) -> Unit
  fn stroke_rounded_rect(Self, RoundedRect, Color, Double) -> Unit
  /// Stroke a segment in logical coordinates, independently of font coverage.
  fn draw_line(Self, Point, Point, Color, Double) -> Unit
  fn draw_text(Self, TextRun) -> Unit
  fn draw_image(Self, Image, ImagePlacement) -> Unit
  fn push_clip(Self, Rect) -> Unit
  fn pop_clip(Self) -> Unit
  /// Multiply each primitive's alpha by the accumulated opacity during draw.
  /// Invoke draw synchronously and restore the previous opacity afterwards.
  fn with_opacity(Self, Double, () -> Unit) -> Unit
}

///|
pub fn Color::rgba(
  r~ : Int32,
  g~ : Int32,
  b~ : Int32,
  a~ : Int32 = 255,
) -> Color {
  {
    r: color_byte_to_unit(r),
    g: color_byte_to_unit(g),
    b: color_byte_to_unit(b),
    a: color_byte_to_unit(a),
  }
}

///|
pub fn Color::rgb(r~ : Int32, g~ : Int32, b~ : Int32) -> Color {
  Color::rgba(r~, g~, b~)
}

///|
pub fn Color::transparent() -> Color {
  Color::rgba(r=0, g=0, b=0, a=0)
}

///|
pub fn Color::black() -> Color {
  Color::rgb(r=0, g=0, b=0)
}

///|
pub fn Color::white() -> Color {
  Color::rgb(r=255, g=255, b=255)
}

///|
pub fn Color::surface() -> Color {
  Color::rgb(r=245, g=247, b=252)
}

///|
pub fn Color::accent() -> Color {
  Color::rgb(r=28, g=115, b=219)
}

///|
fn color_byte_to_unit(value : Int32) -> Double {
  clamp_double(value.to_double(), 0.0, 255.0) / 255.0
}

///|
pub fn FontSpec::default() -> FontSpec {
  { size: 16.0, }
}

///|
pub fn FontSpec::size(_self : FontSpec, size : Double) -> FontSpec {
  { size, }
}

///|
pub fn FontSpec::point_size(self : Self) -> Double {
  self.size
}

///|
pub fn RoundedRect::RoundedRect(rect~ : Rect, radius~ : Double) -> RoundedRect {
  { rect, radius: max_double(0.0, radius), }
}

///|
/// Shift toward white on dark backgrounds and black on light backgrounds.
/// An amount of zero preserves the input. Alpha is unchanged.
pub fn Color::contrast_shift(color : Color, amount : Double) -> Color {
  let amount = amount.clamp(min=0.0, max=1.0)
  let brightness = color.r * 0.2126 + color.g * 0.7152 + color.b * 0.0722
  let target = if brightness < 0.5 { 1.0 } else { 0.0 }
  {
    ..color,
    r: color.r + (target - color.r) * amount,
    g: color.g + (target - color.g) * amount,
    b: color.b + (target - color.b) * amount,
  }
}
