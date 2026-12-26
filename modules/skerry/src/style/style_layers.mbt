///|
/// Newest first for persistent, constant-time appends.
struct StyleLayers[S] {
  items : @list.List[S]
}

///|
pub fn[S] StyleLayers::StyleLayers() -> StyleLayers[S] {
  { items: @list.List([]), }
}

///|
pub fn[S] StyleLayers::style(
  self : StyleLayers[S],
  value : S,
) -> StyleLayers[S] {
  { items: @list.List::cons(value, self.items), }
}

///|
pub fn[S] StyleLayers::style_token(
  self : StyleLayers[S],
  token : StyleToken[S],
) -> StyleLayers[S] {
  self.style(token.as_style())
}

///|
/// Keep builder calls separate for state resolution and diagnostics.
/// Token and binding sources are evaluated in the consuming view's scope.
pub fn[S : SourceStyle] StyleLayers::as_style(self : StyleLayers[S]) -> S {
  match self.items {
    Empty => Default::default()
    More(value, tail=Empty) => value
    _ => {
      let layers = []
      let mut dynamic = false
      for value in self.items.rev() {
        match source_kind(value) {
          Frozen =>
            for layer in frozen_layers(value) {
              layers.push({ ..layer, fragment: false, })
            }
          kind => {
            if kind is Dynamic {
              dynamic = true
            }
            layers.push({ ..style_fragment(value), fragment: false, })
          }
        }
      }
      SourceStyle::with_source(
        Default::default(),
        Some(
          if dynamic {
            StyleSource(_ => layers)
          } else {
            frozen_source(layers)
          },
        ),
      )
    }
  }
}
