///|
// Exercise the adapter directly until public styles support percentage heights.
fn percentage_fixture(
  row : Bool,
  sibling : Bool,
  fraction : Double,
  grow~ : Double = 0.0,
  fixed~ : Bool = false,
) -> @crater_node.Node {
  let base = {
    ..empty_style(),
    display: Flex,
    box_sizing: BorderBox,
    flex_direction: if row {
      Row
    } else {
      Column
    },
    align_items: Center,
    flex_shrink: 0.0,
    min_width: Length(0.0),
    min_height: Length(0.0),
    width: Length(40.0),
    height: Length(40.0),
  }
  let content = @crater_node.Node::new("content", base, [])
  let children = [
    @crater_node.Node::new("child", { ..base, height: Percent(fraction), }, [
      content,
    ]),
  ]
  if sibling {
    children.push(
      @crater_node.Node::new("sibling", { ..base, height: Length(60.0), }, []),
    )
  }
  let parent = @crater_node.Node::new(
    "parent",
    {
      ..base,
      width: Length(100.0),
      height: if fixed {
        Length(80.0)
      } else {
        Auto
      },
      flex_grow: grow,
    },
    children,
  )
  @crater_node.Node::new(
    "root",
    {
      ..base,
      flex_direction: Column,
      width: Length(200.0),
      height: Length(200.0),
    },
    [parent],
  )
}

///|
test "percentage height contributes its content to an auto flex parent" {
  let state = LayoutState(text_layout_system=policy_text_system())
  defer state.dispose()
  for row in [false, true] {
    for sibling in [false, true] {
      for fraction in [0.5, 1.0, 1.5] {
        let measurements = LayoutMeasurements()
        let root = collect_measurements(
          percentage_fixture(row, sibling, fraction),
          measurements,
        )
        let parent = state.compute_measured_layout(
            root,
            Size(width=200.0, height=200.0),
            measurements,
          ).children[0]
        let expected = if !sibling { 40.0 } else if row { 60.0 } else { 100.0 }
        assert_eq(parent.height, expected)
        assert_eq(parent.children[0].height, expected * fraction)
      }
    }
  }
}

///|
test "fixed height skips intrinsic pass and growing parent follows resize" {
  let state = LayoutState(text_layout_system=policy_text_system())
  defer state.dispose()
  for fixed in [true, false] {
    let measurements = LayoutMeasurements()
    let root = collect_measurements(
      percentage_fixture(
        false,
        false,
        0.5,
        grow=if fixed { 0.0 } else { 1.0 },
        fixed~,
      ),
      measurements,
    )
    for height in [200.0, 120.0, 200.0] {
      let size = @foundation.Size(width=200.0, height~)
      let before = state.layout_pass_count
      let parent = state.compute_measured_layout(
          with_node_style(root, force_size(root.style, size)),
          size,
          measurements,
        ).children[0]
      assert_eq(
        parent.children[0].height,
        if fixed {
          40.0
        } else {
          height * 0.5
        },
      )
      assert_eq(state.layout_pass_count - before, if fixed { 1 } else { 2 })
    }
  }
}

///|
test "nested percentage heights resolve from the allocation at each level" {
  let state = LayoutState(text_layout_system=policy_text_system())
  defer state.dispose()
  for row in [false, true] {
    let measurements = LayoutMeasurements()
    let tree = percentage_fixture(row, false, 0.5)
    let child = tree.children[0].children[0]
    child.children[0] = @crater_node.Node::new("middle", child.style, [
      child.children[0],
    ])
    let root = collect_measurements(tree, measurements)
    let layout = state.compute_measured_layout(
      root,
      Size(width=200.0, height=200.0),
      measurements,
    )
    let parent = layout.children[0]
    assert_eq(parent.height, 40.0)
    assert_eq(parent.children[0].height, 20.0)
    assert_eq(parent.children[0].children[0].height, 10.0)
  }
}

///|
test "resolving percentages does not redistribute flex growth between siblings" {
  let state = LayoutState(text_layout_system=policy_text_system())
  defer state.dispose()
  for (grow, other_grow, expected) in [(1.0, 1.0, 110.0), (0.5, 0.25, 85.0)] {
    let measurements = LayoutMeasurements()
    let tree = percentage_fixture(false, false, 0.5, grow~)
    let other = @crater_node.Node::new(
      "other",
      { ..tree.children[0].style, height: Length(60.0), flex_grow: other_grow, },
      [],
    )
    tree.children.push(other)
    let root = collect_measurements(tree, measurements)
    let layout = state.compute_measured_layout(
      root,
      Size(width=200.0, height=200.0),
      measurements,
    )
    assert_eq(layout.children[0].height, 90.0)
    assert_eq(layout.children[0].children[0].height, 45.0)
    assert_eq(layout.children[1].height, expected)
  }
}
