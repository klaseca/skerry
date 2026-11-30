///|
const CARET_BLINK_INTERVAL_MS : Int32 = 500

///|
fn TextInputState::can_blink(self : TextInputState) -> Bool {
  guard self.focused && !self.selecting else { return false }
  let length = self.value.peek().char_length()
  let (cursor, anchor) = self.selection.peek()
  cursor.max(0).min(length) == anchor.max(0).min(length)
}

///|
fn TextInputState::stop_caret(self : TextInputState) -> Unit {
  let cancel = self.cancel_blink
  self.cancel_blink = None
  if cancel is Some(cancel) {
    cancel()
  }
}

///|
fn TextInputState::restart_caret(self : TextInputState) -> Unit {
  if self.can_blink() && self.host is Some(host) {
    self.blink_deadline = host.now() + CARET_BLINK_INTERVAL_MS.to_double()
  }
  if !self.caret_visible {
    self.caret_visible = true
    if self.host is Some(host) {
      host.invalidate_paint()
    }
  }
  if self.can_blink() {
    self.schedule_caret()
  } else {
    self.stop_caret()
  }
}

///|
fn TextInputState::schedule_caret(self : TextInputState) -> Unit {
  guard self.cancel_blink is None && self.can_blink() && self.host is Some(host) else {
    return
  }
  // Activity extends the deadline without cancelling/reposting on each edit.
  // The existing timer can wake early once and wait out the remaining pause.
  let remaining = self.blink_deadline - host.now()
  let delay = remaining.to_int().max(1)
  let delay = if delay.to_double() < remaining { delay + 1 } else { delay }
  let cancel = host.post_delayed(delay, fn() {
    self.cancel_blink = None
    guard self.can_blink() && self.host is Some(host) else { return }
    let now = host.now()
    if now >= self.blink_deadline {
      self.blink_deadline = now + CARET_BLINK_INTERVAL_MS.to_double()
      self.caret_visible = !self.caret_visible
      host.invalidate_paint()
    }
    // Invalidating can deliver an observer that blurs or disposes the input.
    self.schedule_caret()
  })
  if self.can_blink() && self.host is Some(_) {
    self.cancel_blink = Some(cancel)
  } else {
    cancel()
  }
}
