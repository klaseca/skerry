///|
/// A named, typed group of style declarations. Share the token itself.
/// Two tokens with the same diagnostic name are independent.
struct StyleToken[T] {
  key : TokenKey
  reference : T
}

///|
/// Return a reusable declaration. The consuming element reads the scoped rules
/// when it resolves its styles, so this call needs no active theme.
pub fn[T] StyleToken::as_style(self : StyleToken[T]) -> T {
  self.reference
}

///|
/// Append a rule for this token only. Later rules override supplied fields.
pub fn[T : SourceStyle] Styles::set(
  self : Styles,
  token : StyleToken[T],
  value : T,
) -> Styles {
  let rule = { ..StyleDeclaration(value), token: Some(token.key), }
  { declarations: [..self.declarations, rule], lookups: {}, index: None, }
}

///|
/// Read the rules in the scope of each mounted consumer.
pub fn[T : SourceStyle] StyleToken::StyleToken(name : String) -> StyleToken[T] {
  let key = TokenKey(name)
  let family = style_name((panic : () -> T))
  let source = StyleSource(fn(sheet) { token_layers(sheet, key, family) })
  {
    key,
    reference: SourceStyle::with_source(Default::default(), Some(source)),
  }
}

///|
fn[T] token_layers(
  sheet : StyleSheet,
  key : TokenKey,
  family : String,
) -> Array[StyleLayer[T]] {
  let result = []
  for (index, declaration) in sheet.token_rules(key) {
    let value : T = declaration.get().unwrap()
    result.push({
      value,
      origin: TokenRule(sheet=sheet.id, rule=index, family~, name=key.name),
      fragment: false,
    })
  }
  result
}
