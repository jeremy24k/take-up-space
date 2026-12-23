class_name AnxietyPuzzle
extends CanvasLayer

# =========================
# Puzzle configuration
# =========================
## Returned when Alice says nothing: the "(...)" word, or the time ran out.
const SILENCE := "silence"
const SILENCE_WORD := "(...)"
const SCENE_PATH := "res://global/anxiety_puzzle/anxiety_puzzle.tscn"
const WORD_SCENE := preload("res://global/anxiety_puzzle/thought_word.tscn")
const FONT := preload("res://fonts/m3x6.ttf")
## Screen area the words float in: below the prompt, above the sentence line.
const CLOUD_RECT := Rect2(120, 100, 1040, 340)
## Minimum empty space around each word when scattering them.
## The words fall into random cells of an invisible grid, so the arrows have
## an order underneath while the cloud still looks like a mess (playtest
## 2026-12-22: with free placement "right" could jump to a word in another
## row). A long word takes several cells in a row. More cells than words, so
## there are always empty gaps.
const GRID_COLUMNS: int = 12
const GRID_ROWS: int = 4
## Least space between two words, from edge to edge: in a row each word's
## cells hold it plus half of this on each side; between rows the small step
## up or down (ROW_WOBBLE) never leaves less than MIN_ROW_GAP.
const WORD_MARGIN: float = 32.0
const MIN_ROW_GAP: float = 20.0
## How far a word may sit above or below the middle of its row, as a share of
## what MIN_ROW_GAP leaves free, so it doesn't read as a table.
const ROW_WOBBLE: float = 1.0
const FADE_TIME: float = 0.35
## Holding Space must not pick several words in a row.
const PICK_COOLDOWN: float = 0.2
const STUMBLE_COLOR := Color(1, 0.45, 0.45)
## After a mistake the first word of every answer blinks this color, as a hint.
const HINT_COLOR := Color(1, 0.88, 0.54)
const HINT_BLINKS: int = 3
## Alice's own reaction to a sentence that goes nowhere, shown for a moment
## in place of the prompt. Without it the reshuffle looked like a glitch.
## It stays up there and never blocks picking words: big in the middle it
## felt unfair after a mistake (2026-11-17).
const STUMBLE_LINE := "No... así no."
const STUMBLE_LINE_TIME: float = 1.2
## Running out of time shows big in the middle of the cloud, where the words
## were (up in the prompt it went unnoticed). It pops in from POP_FROM scale.
const CENTER_LINE_FONT_SIZE: int = 72
const CENTER_LINE_POP_FROM: float = 0.6
const CENTER_LINE_POP_TIME: float = 0.22
const CENTER_LINE_FADE: float = 0.2
## Thoughts that crowd in while she tries to talk. Real puzzles only: they
## float as distractors and swap in and out with the extra_words.
const INTRUSIVE_THOUGHTS: PackedStringArray = [
	"¿Me puedo ir a casa?",
	"Me tengo que ir.",
	"Todos me miran.",
	"Quiero irme.",
	"¿Y si me equivoco?",
	"Wilson me espera.",
]
## How many of them are already in the cloud when the puzzle opens.
const INTRUSIVE_AT_START: int = 1
## Seconds between two thoughts swapping (calm -> about to freeze), with a
## random spread so the swaps never fall into a rhythm.
const SWAP_INTERVAL := Vector2(3.2, 1.4)
const SWAP_SPREAD: float = 0.35
const SWAP_FADE: float = 0.25
const ARROW_ACTIONS: Array[StringName] = [&"ui_left", &"ui_right", &"ui_up", &"ui_down"]
## Words of the sentence line, same look as thought_word.tscn: 4x the m3x6
## pixel font, with a thick near-black outline, readable over any scene.
const WORD_FONT_SIZE: int = 64
const WORD_OUTLINE_SIZE: int = 10
const WORD_OUTLINE_COLOR := Color(0.04, 0.01, 0.07)
## Alice's body under the clock: her heartbeat speeds up and gets louder as
## the time runs out, and her breathing comes in softly near the end.
## Only in real puzzles; the mirror rehearsal stays quiet.
const HEARTBEAT := preload("res://audio/sfx/heartbeat_loop.ogg")
const BREATHING := preload("res://audio/sfx/breathing_loop.ogg")
const HEARTBEAT_DB := Vector2(-20.0, -6.0)  # calm -> about to freeze
const HEARTBEAT_PITCH := Vector2(1.0, 1.4)
## Playtest feedback: the panting was too much. It now starts at 60% of the
## time and never gets louder than a background breath.
const BREATHING_DB := Vector2(-40.0, -24.0)
const BREATHING_FROM: float = 0.6
const SILENT_DB: float = -60.0
## The time shows without a clock: the dark edges beat like her heart, a
## double thump that speeds up (beats per second, calm -> about to freeze)
## and pushes further in as the time runs out.
const BEAT_RATE := Vector2(1.0, 2.1)
const BEAT_DEPTH := Vector2(0.02, 0.09)
## When the time runs out it must read as Alice freezing, not as the game
## eating the input: this line takes the prompt's place and the words sink
## and fade before the puzzle closes. One of these at random, never the
## same as last time (in any puzzle). Only when the clock runs out, not when
## she picks "(...)".
const TIME_OUT_LINES: PackedStringArray = [
	"(Se le pasa el momento.)",
	"(Se queda en blanco.)",
	"(Le arde la cara. Siente que todos la miran.)",
	"(Le sudan las manos. Ya no sabe qué iba a decir.)",
	"(Un nudo en la garganta. Nada.)",
	"(Oye su corazón más fuerte que su voz.)",
	"(Un vacío en el estómago. Se calla.)",
	"(Abre la boca. Ya es tarde.)",
]
const TIME_OUT_HOLD: float = 1.4
## The words sink and fade first; then her line shows in the middle.
const TIME_OUT_SINK_TIME: float = 0.5
const TIME_OUT_SINK: float = 24.0
## Right after it opens, Space does nothing for a moment: a press meant to
## finish reading the last line must not say the word already selected.
const OPEN_GRACE: float = 0.5
## Arrow navigation: how much a word off to the side counts against it
## compared with one straight ahead.

@onready var root: Control = $Root
@onready var vignette: ColorRect = $Root/Vignette
@onready var word_cloud: Control = $Root/WordCloud
@onready var sentence_line: HBoxContainer = $Root/SentenceLine
@onready var prompt_label: Label = $Root/Prompt

var _data: AnxietyPuzzleData
var _words: Array[ThoughtWord] = []
var _picked: PackedStringArray = []
var _time_left: float = 0.0
var _cooldown: float = 0.0
var _accepting: bool = false
var _done: bool = false
var _heartbeat: AudioStreamPlayer
var _breathing: AudioStreamPlayer
## Distractor words that can change into another thought. Answer words and
## "(...)" never change, so the puzzle always stays solvable.
var _swappable: Array[ThoughtWord] = []
## The rows, top to bottom (one per grid row). Picked words stay in their
## row (hidden), so their cells stay taken.
var _rows: Array = []
## Which word holds each cell (_grid[row][column]), and the cells of each
## word: [row, first column, cell count].
var _grid: Array = []
var _cells_of: Dictionary = {}
## Words that found no free cells with their margin (should never happen:
## the playtest check counts it).
var _unplaced: int = 0
## The last arrow move, so the opposite arrow goes straight back.
var _came_from: ThoughtWord
var _came_to: ThoughtWord
var _came_direction := Vector2.ZERO
var _swap_timer: float = 0.0
var _beat_phase: float = 0.0
var _center_line: Label
## Bumped by each stumble, so an older one never puts the prompt back early.
var _stumble_token: int = 0

## Emitted once with the key of the answer Alice built, or SILENCE.
signal finished(result: String)

# =========================
# Public entry point
# =========================
## "El Rompecabezas de la Ansiedad": Alice has to build her answer from her
## scrambled thoughts before she freezes. Await it; it frees itself.
## [codeblock]
## var result := await puzzle.run(data)  # "truth", "lie", ... or "silence"
## [/codeblock]
func run(data: AnxietyPuzzleData) -> String:
	# The words are the puzzle, so each language has its own version.
	data = data.for_current_language()
	_data = data
	# The world goes muffled, as if under water, while she is stuck here.
	SoundManager.set_muffled(true)
	# Saving the .tres from the editor has dropped extra_words more than once,
	# silently: say so instead of quietly playing an easier puzzle.
	if not data.relaxed and data.extra_words.is_empty():
		push_warning("Anxiety puzzle '%s' has no extra_words (distractors)" % data.resource_path)
	_time_left = data.time_limit
	prompt_label.text = data.prompt
	if not data.relaxed:
		_heartbeat = _make_loop(HEARTBEAT)
		_breathing = _make_loop(BREATHING)
	_spawn_words()
	root.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 1.0, FADE_TIME)
	await tween.finished
	_accepting = true
	_cooldown = OPEN_GRACE
	if data.hint_from_start:
		_blink_answer_starts()
	var result: String = await finished
	return result

## Plays a puzzle from a Dialogic [signal arg="anxiety_puzzle:<id>"] handler.
## Pausing Dialogic here, inside the signal event, keeps it from running the
## next event (the if on {anxiety_result}) until the puzzle has an answer.
## The scene decides which puzzle an id means; this only runs it.
static func play_from_dialogic(host: Node, data: AnxietyPuzzleData) -> void:
	Dialogic.paused = true
	# Loaded, not preloaded: the scene's own script cannot preload it.
	var puzzle := (load(SCENE_PATH) as PackedScene).instantiate() as AnxietyPuzzle
	host.add_child(puzzle)
	var result := await puzzle.run(data)
	Dialogic.VAR.set_variable("anxiety_result", result)
	Dialogic.paused = false

# =========================
# Words
# =========================
## Every word of every answer, plus the distractors and the silence option,
## all mixed in one cloud: Alice does not know yet what she is going to say.
func _spawn_words() -> void:
	var texts: PackedStringArray = []
	for key in _data.phrases:
		for word in _data.phrases[key]:
			if not texts.has(word):
				texts.append(word)
	var answer_count := texts.size()
	for word in _data.extra_words:
		if not texts.has(word):
			texts.append(word)
	if not _data.relaxed:
		var intrusive := _intrusive_thoughts()
		intrusive.shuffle()
		for thought in intrusive.slice(0, INTRUSIVE_AT_START):
			if not texts.has(thought):
				texts.append(thought)
	var swappable_count := texts.size() - answer_count
	texts.append(SILENCE_WORD)
	for i in texts.size():
		var word := WORD_SCENE.instantiate() as ThoughtWord
		word_cloud.add_child(word)
		word.setup(texts[i])
		word.pressed.connect(_on_word_pressed.bind(word))
		_words.append(word)
		if i >= answer_count and i < answer_count + swappable_count:
			_swappable.append(word)
	_swap_timer = _next_swap_delay()
	_scatter_words()

## Drops every word into random free cells of the grid and selects the first
## one, so an arrow or Space always does something. Also after a stumble,
## with a new layout.
func _scatter_words() -> void:
	_words.shuffle()
	_grid = []
	for r in GRID_ROWS:
		var row: Array = []
		row.resize(GRID_COLUMNS)
		_grid.append(row)
	_cells_of.clear()
	_unplaced = 0
	# The widest first, while the grid is still empty enough to take them.
	var by_width := _words.duplicate()
	for word in by_width:
		word.show()
		word.modulate.a = 1.0
		word.reset_size()
	by_width.sort_custom(func(a: ThoughtWord, b: ThoughtWord) -> bool: return a.size.x > b.size.x)
	for word in by_width:
		if not _drop_in_free_cells(word):
			_unplaced += 1
			push_warning("AnxietyPuzzle: no free cells for '%s'" % word.text)
	_rebuild_rows()
	_came_to = null
	_focus_first_word()

func _cell_size() -> Vector2:
	return Vector2(CLOUD_RECT.size.x / GRID_COLUMNS, CLOUD_RECT.size.y / GRID_ROWS)

## Cells a word needs in a row: itself plus half the margin on each side.
func _cells_needed(word: ThoughtWord) -> int:
	return ceili((word.size.x + WORD_MARGIN) / _cell_size().x)

## Puts a word in a random run of free cells of one row (somewhere inside
## the run, a little up or down), and takes those cells. False if no row
## has a free run long enough.
func _drop_in_free_cells(word: ThoughtWord) -> bool:
	var need := _cells_needed(word)
	var runs: Array = []
	for r in GRID_ROWS:
		for c in GRID_COLUMNS - need + 1:
			var free := true
			for k in need:
				if _grid[r][c + k] != null:
					free = false
					break
			if free:
				runs.append(Vector2i(r, c))
	if runs.is_empty():
		return false
	var run: Vector2i = runs.pick_random()
	var cell := _cell_size()
	var slack := need * cell.x - word.size.x - WORD_MARGIN
	var x := CLOUD_RECT.position.x + run.y * cell.x + WORD_MARGIN / 2.0 + randf() * slack
	var room := maxf(cell.y - word.size.y - MIN_ROW_GAP, 0.0)
	var y := CLOUD_RECT.position.y + run.x * cell.y + (cell.y - word.size.y) / 2.0 \
			+ randf_range(-1.0, 1.0) * room / 2.0 * ROW_WOBBLE
	word.base_position = Vector2(x, y).round()
	word.position = word.base_position
	for k in need:
		_grid[run.x][run.y + k] = word
	_cells_of[word] = [run.x, run.y, need]
	return true

func _free_cells_of(word: ThoughtWord) -> void:
	if not _cells_of.has(word):
		return
	var cells: Array = _cells_of[word]
	for k in cells[2]:
		_grid[cells[0]][cells[1] + k] = null
	_cells_of.erase(word)

func _rebuild_rows() -> void:
	_rows = []
	for r in GRID_ROWS:
		_rows.append([])
	for word in _cells_of:
		_rows[_cells_of[word][0]].append(word)

func _row_of(word: ThoughtWord) -> int:
	return _cells_of[word][0] if _cells_of.has(word) else -1

## The words of a row still on screen, left to right.
func _shown_in_row(r: int) -> Array:
	var shown: Array = _rows[r].filter(func(word: ThoughtWord) -> bool: return word.visible)
	shown.sort_custom(func(a: ThoughtWord, b: ThoughtWord) -> bool: return a.base_position.x < b.base_position.x)
	return shown

func _center_x(word: ThoughtWord) -> float:
	return word.base_position.x + word.size.x / 2.0

func _intrusive_thoughts() -> Array[String]:
	var thoughts: Array[String] = []
	for thought in INTRUSIVE_THOUGHTS:
		thoughts.append(tr(thought))
	return thoughts

# =========================
# Swapping thoughts
# =========================
## Her head does not hold still: every few seconds one distractor fades out
## and comes back somewhere else as another thought. Faster under pressure.
func _update_swaps(delta: float, pressure: float) -> void:
	_swap_timer -= delta
	if _swap_timer > 0.0:
		return
	_swap_timer = _next_swap_delay(pressure)
	_swap_one_thought()

func _next_swap_delay(pressure: float = 0.0) -> float:
	var delay := lerpf(SWAP_INTERVAL.x, SWAP_INTERVAL.y, pressure)
	return delay * randf_range(1.0 - SWAP_SPREAD, 1.0 + SWAP_SPREAD)

func _swap_one_thought() -> void:
	# The focused word is the one she is holding on to: it never slips away.
	var candidates := _swappable.filter(func(word: ThoughtWord) -> bool:
		return word.visible and not word.has_focus() and word.modulate.a >= 1.0)
	if candidates.is_empty():
		return
	var shown: PackedStringArray = []
	for word in _words:
		shown.append(word.text)
	var pool: PackedStringArray = []
	for text in Array(_data.extra_words) + _intrusive_thoughts():
		if not shown.has(text) and not pool.has(text):
			pool.append(text)
	if pool.is_empty():
		return
	var slipping: ThoughtWord = candidates.pick_random()
	var tween := slipping.create_tween()
	tween.tween_property(slipping, "modulate:a", 0.0, SWAP_FADE)
	tween.tween_callback(_replace_thought.bind(slipping, pool))
	tween.tween_property(slipping, "modulate:a", 1.0, SWAP_FADE)

## The new thought lands in free cells where it fits with its margin, so no
## other word moves and the focus stays put. One of the pool's texts that
## fits somewhere; if none does, the old one comes back where it was.
func _replace_thought(word: ThoughtWord, pool: PackedStringArray) -> void:
	# Picked (hidden) while fading out: the next scatter brings it back as is.
	if _done or not word.visible:
		return
	var old_text := word.text
	var old_cells: Array = _cells_of.get(word, [])
	var old_position := word.base_position
	_free_cells_of(word)
	var texts := Array(pool)
	texts.shuffle()
	var placed := false
	for text in texts:
		word.text = text
		word.reset_size()
		if _drop_in_free_cells(word):
			placed = true
			break
	if not placed:
		word.text = old_text
		word.reset_size()
		word.base_position = old_position
		if not old_cells.is_empty():
			for k in old_cells[2]:
				_grid[old_cells[0]][old_cells[1] + k] = word
			_cells_of[word] = old_cells
	_rebuild_rows()

## The first word of the top row still holding any. Never "(...)" unless it
## is the only one left: that one ends the puzzle.
func _focus_first_word() -> void:
	for r in _rows.size():
		for word in _shown_in_row(r):
			if word.text != SILENCE_WORD:
				word.grab_focus()
				return
	for word in _words:
		if word.visible:
			word.grab_focus()
			return

## Where an arrow leads (playtest 2026-12-22: free placement made it a
## guess). Left and right walk the word's own row. Up and down go to the next
## row in that direction that still has words, to the one nearest across.
## The opposite of the last arrow goes straight back to the word it came
## from, if it is still there. Nothing at the end of a row or the top/bottom
## row: the focus stays.
func _word_towards(from: ThoughtWord, direction: Vector2) -> ThoughtWord:
	if from == _came_to and direction == -_came_direction \
			and is_instance_valid(_came_from) and _came_from.visible:
		return _came_from
	var r := _row_of(from)
	if direction.x != 0.0:
		var row := _shown_in_row(r)
		var k := row.find(from) + int(direction.x)
		return row[k] if k >= 0 and k < row.size() else null
	var step := int(direction.y)
	var next_row := r + step
	while next_row >= 0 and next_row < _rows.size():
		var nearest := _nearest_across(_shown_in_row(next_row), _center_x(from), false)
		if nearest:
			return nearest
		next_row += step
	return null

func _nearest_across(words: Array, x: float, skip_silence: bool) -> ThoughtWord:
	var best: ThoughtWord = null
	for word in words:
		if skip_silence and word.text == SILENCE_WORD:
			continue
		if best == null or absf(_center_x(word) - x) < absf(_center_x(best) - x):
			best = word
	return best

## After a pick, the nearest word to the one just picked, so the cursor stays
## where the player was looking: in its row if any is left there, else in the
## closest row with words (below first when two are as close). "(...)" only
## if it is the last one.
func _focus_after_pick(picked: ThoughtWord) -> void:
	var r := _row_of(picked)
	var x := _center_x(picked)
	for distance in _rows.size():
		for candidate_row in [r + distance, r - distance]:
			if candidate_row < 0 or candidate_row >= _rows.size():
				continue
			var nearest := _nearest_across(_shown_in_row(candidate_row), x, true)
			if nearest:
				nearest.grab_focus()
				return
	_focus_first_word()

func _focused_word() -> ThoughtWord:
	for word in _words:
		if word.has_focus():
			return word
	return null

# =========================
# Building the sentence
# =========================
func _on_word_pressed(word: ThoughtWord) -> void:
	if not _accepting or _cooldown > 0.0:
		return
	_cooldown = PICK_COOLDOWN
	if word.text == SILENCE_WORD:
		_finish(SILENCE)
		return

	_picked.append(word.text)
	word.hide()
	sentence_line.add_child(_make_sentence_word(word.text))
	_came_to = null
	_focus_after_pick(word)

	var answer := _matching_answer()
	if answer == "":
		_stumble()
	elif _data.phrases[answer].size() == _picked.size():
		_finish(answer)

## The answer the picked words are building, or "" if no answer starts like
## that. A complete match always wins over a longer answer that also fits.
func _matching_answer() -> String:
	var partial := ""
	for key in _data.phrases:
		var words: PackedStringArray = _data.phrases[key]
		if words.size() < _picked.size() or words.slice(0, _picked.size()) != _picked:
			continue
		if words.size() == _picked.size():
			return key
		partial = key
	return partial

## Wrong word: the half-built sentence shakes, falls apart and every thought
## scatters again. It also costs her a bit of time.
func _stumble() -> void:
	_accepting = false
	if not _data.relaxed:
		_time_left -= _data.mistake_penalty
	sentence_line.modulate = STUMBLE_COLOR
	var start := sentence_line.position
	var tween := create_tween()
	for step in [9, -9, 6, -6, 3, 0]:
		tween.tween_property(sentence_line, "position:x", start.x + step, 0.04)
	_show_stumble_line()
	await tween.finished
	if _done:
		return
	for child in sentence_line.get_children():
		child.queue_free()
	sentence_line.modulate = Color.WHITE
	_picked.clear()
	_scatter_words()
	_accepting = not _done
	_blink_answer_starts()

## Shows Alice's reaction where the prompt is, then puts the prompt back
## (unless a newer stumble replaced it meanwhile).
func _show_stumble_line() -> void:
	_stumble_token += 1
	var token := _stumble_token
	prompt_label.text = STUMBLE_LINE
	await get_tree().create_timer(STUMBLE_LINE_TIME).timeout
	if is_instance_valid(prompt_label) and not _done and token == _stumble_token:
		prompt_label.text = _data.prompt

## Alice's reaction big in the middle of the cloud: it pops in (and shakes a
## little if asked), holds, and fades out. Await it.
func _show_center_line(text: String, hold: float, shake: bool) -> void:
	if _center_line == null:
		_center_line = Label.new()
		_center_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_center_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_center_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_center_line.add_theme_font_override("font", FONT)
		_center_line.add_theme_font_size_override("font_size", CENTER_LINE_FONT_SIZE)
		_center_line.add_theme_color_override("font_outline_color", WORD_OUTLINE_COLOR)
		_center_line.add_theme_constant_override("outline_size", WORD_OUTLINE_SIZE)
		_center_line.add_theme_color_override("font_color", prompt_label.get_theme_color("font_color"))
		_center_line.position = CLOUD_RECT.position
		_center_line.size = CLOUD_RECT.size
		_center_line.pivot_offset = CLOUD_RECT.size / 2.0
		_center_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(_center_line)
	_center_line.text = text
	_center_line.show()
	_center_line.modulate.a = 0.0
	_center_line.scale = Vector2.ONE * CENTER_LINE_POP_FROM
	_center_line.position = CLOUD_RECT.position
	var pop := create_tween().set_parallel(true)
	pop.tween_property(_center_line, "modulate:a", 1.0, CENTER_LINE_FADE)
	pop.tween_property(_center_line, "scale", Vector2.ONE, CENTER_LINE_POP_TIME) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await pop.finished
	if shake:
		var shaking := create_tween()
		for step in [6, -6, 4, -4, 2, 0]:
			shaking.tween_property(_center_line, "position:x", CLOUD_RECT.position.x + step, 0.04)
		await shaking.finished
	await get_tree().create_timer(hold).timeout
	var out := create_tween()
	out.tween_property(_center_line, "modulate:a", 0.0, CENTER_LINE_FADE)
	await out.finished
	_center_line.hide()

## Second hint: after a mistake (or from the start, in a tutorial puzzle), the
## words every answer starts with blink, so the player knows where to begin
## without being told the whole order.
func _blink_answer_starts() -> void:
	var starts: PackedStringArray = []
	for key in _data.phrases:
		starts.append(_data.phrases[key][0])
	for word in _words:
		if not starts.has(word.text):
			continue
		var tween := word.create_tween()
		for blink in HINT_BLINKS:
			tween.tween_property(word, "modulate", HINT_COLOR, 0.18)
			tween.tween_property(word, "modulate", Color.WHITE, 0.18)

func _make_sentence_word(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", WORD_FONT_SIZE)
	label.add_theme_color_override("font_outline_color", WORD_OUTLINE_COLOR)
	label.add_theme_constant_override("outline_size", WORD_OUTLINE_SIZE)
	return label

# =========================
# Time pressure
# =========================
## Arrows move between the words here, before the GUI's own navigation.
func _input(event: InputEvent) -> void:
	if not _accepting:
		return
	for action in ARROW_ACTIONS:
		if not event.is_action_pressed(action, true):
			continue
		get_viewport().set_input_as_handled()
		var current := _focused_word()
		if current == null:
			_focus_first_word()
			return
		var direction := _arrow_direction(action)
		var next := _word_towards(current, direction)
		if next:
			_came_from = current
			_came_to = next
			_came_direction = direction
			next.grab_focus()
		return

func _arrow_direction(action: StringName) -> Vector2:
	match action:
		&"ui_left":
			return Vector2.LEFT
		&"ui_right":
			return Vector2.RIGHT
		&"ui_up":
			return Vector2.UP
	return Vector2.DOWN

func _process(delta: float) -> void:
	if not _accepting:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	# A rehearsal has no clock: no pressure, no closing vignette, no freezing.
	# A real puzzle starts ticking as soon as the words are up: the mirror
	# already taught how to play, so there is no grace time to read.
	if _data.relaxed:
		return
	_time_left -= delta
	var pressure := clampf(1.0 - _time_left / _data.time_limit, 0.0, 1.0)
	vignette.material.set_shader_parameter("pressure", pressure)
	_beat_phase = fmod(_beat_phase + delta * lerpf(BEAT_RATE.x, BEAT_RATE.y, pressure), 1.0)
	vignette.material.set_shader_parameter("beat",
		_heartbeat_pulse(_beat_phase) * lerpf(BEAT_DEPTH.x, BEAT_DEPTH.y, pressure))
	for word in _words:
		word.pressure = pressure
	_heartbeat.volume_db = lerpf(HEARTBEAT_DB.x, HEARTBEAT_DB.y, pressure)
	_heartbeat.pitch_scale = lerpf(HEARTBEAT_PITCH.x, HEARTBEAT_PITCH.y, pressure)
	var breath := clampf((pressure - BREATHING_FROM) / (1.0 - BREATHING_FROM), 0.0, 1.0)
	_breathing.volume_db = lerpf(BREATHING_DB.x, BREATHING_DB.y, breath)
	_update_swaps(delta, pressure)
	if _time_left <= 0.0:
		_run_out_of_time()

static var _last_time_out_line: String = ""

func _next_time_out_line() -> String:
	var choices := Array(TIME_OUT_LINES).filter(func(line: String) -> bool:
		return line != _last_time_out_line)
	_last_time_out_line = choices.pick_random()
	return _last_time_out_line

## Lub-dub: a strong thump and a softer one right after, then rest.
func _heartbeat_pulse(phase: float) -> float:
	var lub := exp(-pow(phase / 0.07, 2.0))
	var dub := 0.6 * exp(-pow((phase - 0.2) / 0.07, 2.0))
	return maxf(lub, dub)

## She froze: the moment slips away on screen before the puzzle closes, so
## running out of time reads as part of the story.
func _run_out_of_time() -> void:
	if _done or not _accepting:
		return
	_accepting = false
	var sink := create_tween().set_parallel(true)
	for word in _words:
		if word.visible:
			word.release_focus()
			sink.tween_property(word, "modulate:a", 0.0, TIME_OUT_SINK_TIME)
			sink.tween_property(word, "base_position:y", word.base_position.y + TIME_OUT_SINK, TIME_OUT_SINK_TIME)
	sink.tween_property(sentence_line, "modulate:a", 0.0, TIME_OUT_SINK_TIME)
	await sink.finished
	await _show_center_line(_next_time_out_line(), TIME_OUT_HOLD, false)
	_finish(SILENCE)

# =========================
# Ending
# =========================
func _finish(result: String) -> void:
	if _done:
		return
	_done = true
	_accepting = false
	SoundManager.set_muffled(false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(root, "modulate:a", 0.0, FADE_TIME)
	for loop_player in [_heartbeat, _breathing]:
		if loop_player:
			tween.tween_property(loop_player, "volume_db", SILENT_DB, FADE_TIME)
	await tween.finished
	finished.emit(result)
	queue_free()

# =========================
# Body sounds
# =========================
func _make_loop(stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = SILENT_DB
	add_child(player)
	player.play()
	return player
