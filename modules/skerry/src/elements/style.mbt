///|
pub(open) trait FlexStyled {
  fn update_style(
    Self,
    (@style.StyleLayers[FlexStyle]) -> @style.StyleLayers[FlexStyle],
  ) -> Self
  fn style(Self, FlexStyle) -> Self = _
  fn style_token(Self, @style.StyleToken[FlexStyle]) -> Self = _
}

///|
impl FlexStyled with fn style(self, value) {
  self.update_style(styles => styles.style(value))
}

///|
impl FlexStyled with fn style_token(self, token) {
  self.update_style(styles => styles.style_token(token))
}

///|
pub(open) trait BoxStyled {
  fn update_style(
    Self,
    (@style.StyleLayers[@style.BoxStyle]) -> @style.StyleLayers[@style.BoxStyle],
  ) -> Self
  fn style(Self, @style.BoxStyle) -> Self = _
  fn style_token(Self, @style.StyleToken[@style.BoxStyle]) -> Self = _
}

///|
impl BoxStyled with fn style(self, value) {
  self.update_style(styles => styles.style(value))
}

///|
impl BoxStyled with fn style_token(self, token) {
  self.update_style(styles => styles.style_token(token))
}
