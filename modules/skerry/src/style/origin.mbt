///|
/// Value-only provenance of a materialized style declaration. Sheet IDs identify
/// the effective lookup provider. ThemeRule indices are per family.
/// TokenRule indices refer to the full ordered sheet, including unkeyed rules.
/// Projection records types, not the field name of an opaque selector lambda.
/// Provenance describes evaluation; it never assigns priority to a declaration.
#derive(Eq, Debug)
pub(all) enum StyleOrigin {
  Local(String)
  ComponentDefault(StyleOrigin)
  Binding(String, StyleOrigin)
  ThemeRule(
    sheet~ : Int32,
    rule~ : Int32,
    family~ : String,
    source~ : StyleOrigin,
  )
  TokenRule(sheet~ : Int32, rule~ : Int32, family~ : String, name~ : String)
  Projection(from~ : String, to~ : String, source~ : StyleOrigin)
  Merged(StyleOrigin, StyleOrigin)
  Nested(StyleOrigin, StyleOrigin)
}

///|
pub extend StyleOrigin with Eq::{equal, not_equal}

///|
pub extend StyleOrigin with Debug::{to_repr}

///|
fn StyleOrigin::is_inherited_rule(self : Self) -> Bool {
  match self {
    ComponentDefault(_) | ThemeRule(..) | TokenRule(..) => true
    Binding(_, source) | Projection(source~, ..) => source.is_inherited_rule()
    Merged(left, right) => left.is_inherited_rule() && right.is_inherited_rule()
    Nested(outer, inner) =>
      outer.is_inherited_rule() || inner.is_inherited_rule()
    Local(_) => false
  }
}

///|
fn nest_origin(outer : StyleOrigin, inner : StyleOrigin) -> StyleOrigin {
  match (outer, inner) {
    (Local(_), inner) => inner
    (outer, Local(_)) => outer
    (outer, inner) => Nested(outer, inner)
  }
}
