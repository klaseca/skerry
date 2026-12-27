///|
fn scene_block_damage(before : SceneBlock, after : SceneBlock) -> Rect? {
  if physical_equal(before, after) {
    return None
  }
  match (before.content, after.content) {
    (Commands(old), Commands(next)) => scene_command_damage(old[:], next[:])
    (Group(old), Group(next)) => {
      let mut first = 0
      while first < old.length() &&
            first < next.length() &&
            physical_equal(old[first], next[first]) {
        first += 1
      }
      let mut old_end = old.length()
      let mut next_end = next.length()
      while old_end > first &&
            next_end > first &&
            physical_equal(old[old_end - 1], next[next_end - 1]) {
        old_end -= 1
        next_end -= 1
      }
      if old.length() == next.length() {
        let mut result = None
        for index in first..<old_end {
          if scene_block_damage(old[index], next[index]) is Some(rect) {
            result = scene_union(result, rect)
          }
        }
        return result
      }
      // Structural edits compare only the unmatched blocks. Ordinary local
      // paints recurse through aligned groups and skip shared branches entirely.
      let old_commands = []
      let next_commands = []
      for index in first..<old_end {
        old[index].collect_commands(old_commands)
      }
      for index in first..<next_end {
        next[index].collect_commands(next_commands)
      }
      scene_command_damage(old_commands[:], next_commands[:])
    }
    _ => {
      let old = []
      let next = []
      before.collect_commands(old)
      after.collect_commands(next)
      scene_command_damage(old[:], next[:])
    }
  }
}

///|
fn scene_command_damage(
  old : ArrayView[SceneCommand],
  next : ArrayView[SceneCommand],
) -> Rect? {
  let mut first = 0
  while first < old.length() &&
        first < next.length() &&
        same_scene_command(old[first], next[first]) {
    first += 1
  }
  let mut old_end = old.length()
  let mut next_end = next.length()
  while old_end > first &&
        next_end > first &&
        same_scene_command(old[old_end - 1], next[next_end - 1]) {
    old_end -= 1
    next_end -= 1
  }
  let mut result = None
  if old.length() == next.length() {
    for index in first..<old_end {
      if !same_scene_command(old[index], next[index]) {
        if old[index].command is Opacity(a, before) &&
          next[index].command is Opacity(b, after) &&
          a == b &&
          old[index].clip == next[index].clip {
          if scene_block_damage(before, after) is Some(rect) {
            result = scene_union(result, rect)
          }
          continue
        }
        result = scene_union(result, old[index].bounds)
        result = scene_union(result, next[index].bounds)
      }
    }
    return result
  }
  for index in first..<old_end {
    result = scene_union(result, old[index].bounds)
  }
  for index in first..<next_end {
    result = scene_union(result, next[index].bounds)
  }
  result
}
