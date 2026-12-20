///|
// Pixel tests cannot distinguish subtree reuse from visiting every cached leaf.
// Inspect block identity here to verify the retained storage and index lifetime.
test "local recording shares an entire sibling branch and keeps its index" {
  let pulse = @reactive.signal(false)
  let scope = @reactive.Scope::root()
  defer scope.dispose()
  let view = scope.run(() => {
    @elements.column([
      @elements.column(
        Array::makei(64, _ => @elements.box(style=@style.BoxStyle().height(2.0))),
      ),
      element(
        style=@style.BoxStyle().height(10.0),
        reactivity=Reactivity::paint(() => ignore(pulse.get())),
        painter=Painter::empty(),
      ),
    ])
  })
  let state = LayoutState(text_layout_system=policy_text_system())
  defer state.dispose()
  let stop = scope.run(() => {
    view.mount_reactivity(
      mark_layout_dirty=() => state.invalidate(),
      mark_paint_dirty=() => state.invalidate_paint(),
      on_paint_change=id => state.invalidate_paint(node_id=id),
    )
  })
  defer stop()
  let size = @foundation.Size(width=100.0, height=200.0)
  ignore(state.record_scene(view, size~, focused_path=None))
  let entries = state.paint_cache.entries
  let root = entries[view.node.id].block.unwrap()
  let sibling_id = view.node.children.val[0].id
  let sibling = entries[sibling_id].block.unwrap()
  let leaf_id = view.node.children.val[0].children.val[10].id
  let leaf = entries[leaf_id].block.unwrap()
  pulse.set(true)
  ignore(state.record_scene(view, size~, focused_path=None))
  assert_true(physical_equal(entries, state.paint_cache.entries))
  assert_false(physical_equal(root, entries[view.node.id].block.unwrap()))
  assert_true(physical_equal(sibling, entries[sibling_id].block.unwrap()))
  assert_true(physical_equal(leaf, entries[leaf_id].block.unwrap()))
  // A control-state change invalidates both the old/new targets and ancestors.
  ignore(state.record_scene(view, size~, focused_path=Some([0, 3])))
  assert_false(physical_equal(sibling, entries[sibling_id].block.unwrap()))
  assert_true(physical_equal(leaf, entries[leaf_id].block.unwrap()))
  state.dispose()
  assert_true(state.paint_cache.entries.is_empty())
  assert_true(state.paint_cache.geometry is None)
  assert_true(state.paint_cache.layers.is_empty())
}
