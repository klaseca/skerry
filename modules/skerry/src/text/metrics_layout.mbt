///|
fn MetricsTextEngine::measure(
  self : MetricsTextEngine,
  input : TextMeasureInput,
) -> TextMetrics {
  let generation = self.cache_generation
  let key : MeasureCacheKey = { text: input.text, font: input.font, }
  let cacheable = self.cache_enabled &&
    input.text.length() <= CACHE_PAYLOAD_LIMIT / 2 &&
    key == key
  if cacheable && self.metrics_cache.get(key) is Some(metrics) {
    return metrics
  }
  self.measure_count += 1
  let metrics = (self.provider.measure)(input)
  if cacheable &&
    generation == self.cache_generation &&
    metrics_payload_bytes(input, metrics) is Some(bytes) {
    let retained = {
      ..metrics,
      caret_positions: metrics.caret_positions.copy(),
    }
    self.metrics_cache.put(key, retained, bytes)
    retained
  } else {
    metrics
  }
}

///|
fn layout_from_metrics(
  system : MetricsTextEngine,
  input : TextLayoutInput,
) -> TextLayoutResult {
  let base = system.measure(TextMeasureInput(text=input.text, font=input.font))
  let lines = match input.max_width {
    Some(max_width) =>
      layout_lines_from_metrics(
        system,
        input.text,
        input.font,
        max_width.max(0.0),
        base.line_height,
        base.baseline,
      )
    None =>
      unwrapped_lines_from_metrics(
        system,
        input.text,
        input.font,
        base.width,
        base.line_height,
        base.baseline,
      )
  }
  let width = lines.fold(init=0.0, fn(acc, line) { acc.max(line.width) })
  let height = lines.length().to_double() * base.line_height
  TextLayoutResult(
    lines~,
    size=Size(width~, height~),
    baseline=base.baseline,
    geometry=metrics_text_geometry(system, input, base, lines),
  )
}

///|
fn unwrapped_lines_from_metrics(
  system : MetricsTextEngine,
  text : String,
  font : @foundation.FontSpec,
  width : Double,
  line_height : Double,
  baseline : Double,
) -> Array[TextLayoutLine] {
  let lines : Array[TextLayoutLine] = []
  if !text.contains("\n") {
    push_layout_line(lines, text, width, line_height, baseline)
  } else {
    for paragraph in text.split("\n") {
      let line_text = paragraph.to_owned()
      push_layout_line(
        lines,
        line_text,
        measured_width(system, line_text, font),
        line_height,
        baseline,
      )
    }
  }
  if lines.is_empty() {
    push_layout_line(lines, "", 0.0, line_height, baseline)
  }
  for index, line in lines {
    lines[index] = { ..line, y: index.to_double() * line_height, }
  }
  lines
}

///|
fn layout_lines_from_metrics(
  system : MetricsTextEngine,
  text : String,
  font : @foundation.FontSpec,
  max_width : Double,
  line_height : Double,
  baseline : Double,
) -> Array[TextLayoutLine] {
  let lines : Array[TextLayoutLine] = []
  for paragraph in text.split("\n") {
    append_paragraph_lines(
      system,
      lines,
      paragraph.to_owned(),
      font,
      max_width,
      line_height,
      baseline,
    )
  }
  if lines.is_empty() {
    push_layout_line(lines, "", 0.0, line_height, baseline)
  }
  for index, line in lines {
    lines[index] = { ..line, y: index.to_double() * line_height, }
  }
  lines
}

///|
fn append_paragraph_lines(
  system : MetricsTextEngine,
  lines : Array[TextLayoutLine],
  paragraph : String,
  font : @foundation.FontSpec,
  max_width : Double,
  line_height : Double,
  baseline : Double,
) -> Unit {
  if paragraph.is_empty() {
    push_layout_line(lines, "", 0.0, line_height, baseline)
  } else if max_width <= 0.0 {
    push_layout_line(
      lines,
      paragraph,
      measured_width(system, paragraph, font),
      line_height,
      baseline,
    )
  } else {
    append_wrapped_paragraph(
      system, lines, paragraph, font, max_width, line_height, baseline,
    )
  }
}

///|
fn append_wrapped_paragraph(
  system : MetricsTextEngine,
  lines : Array[TextLayoutLine],
  paragraph : String,
  font : @foundation.FontSpec,
  max_width : Double,
  line_height : Double,
  baseline : Double,
) -> Unit {
  let mut current = ""
  let mut current_width = 0.0
  for char in paragraph {
    let candidate = current + String::from_array([char])
    let candidate_width = measured_width(system, candidate, font)
    if !current.is_empty() && candidate_width > max_width {
      push_layout_line(lines, current, current_width, line_height, baseline)
      current = String::from_array([char])
      current_width = measured_width(system, current, font)
    } else {
      current = candidate
      current_width = candidate_width
    }
  }
  if !current.is_empty() {
    push_layout_line(lines, current, current_width, line_height, baseline)
  }
}

///|
fn measured_width(
  system : MetricsTextEngine,
  text : String,
  font : @foundation.FontSpec,
) -> Double {
  system.measure(TextMeasureInput(text~, font~)).width
}

///|
fn push_layout_line(
  lines : Array[TextLayoutLine],
  text : String,
  width : Double,
  line_height : Double,
  baseline : Double,
) -> Unit {
  lines.push({ text, x: 0.0, y: 0.0, width, height: line_height, baseline, })
}
