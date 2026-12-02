extends Node2D
# rigfx world — GBA-era METROID-style side-scrolling metroidvania foundation.
# Data-driven from the n8n webhook (world.json): entities/env/hero now seed the
# starting room's biome palette, enemy roster and prop placement along solid ground.
# rigfx pixel-art characters remain the hero / NPCs / enemies.

const WORLD_URL := "https://n8n-public.balmacefa.com/webhook/rigfx-world"
const PX := 16.0  # pixels per world unit (used to spread webhook entity coords)

# --- side-scroller physics ---------------------------------------------------
const GRAVITY := 1500.0
const MAX_FALL_SPEED := 900.0
const MOVE_SPEED := 190.0
const AIR_CONTROL := 0.8
const JUMP_VELOCITY := -520.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.12
const JUMP_CUT_MULT := 0.45

# --- room layout (pixels) ---------------------------------------------------
const FLOOR_Y := 400.0
const ROOM_LEFT := -300.0
const ROOM_RIGHT := 2200.0

var player: CharacterBody2D
var hero: AnimatedSprite2D
var cam: Camera2D
var content: Node2D
var world_layer: Node2D
var coins: Array = []
var score := 0
var hud: Label
var banner: Label
var http: HTTPRequest
var rng := RandomNumberGenerator.new()
var frame_cache := {}

var ground_rects: Array[Rect2] = []   # standable platforms (floor + ledges), used for grounding logic
var solid_rects: Array[Rect2] = []    # every collider including side walls

var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var jump_held_prev := false

# --- beam weapon (Metroid-style ranged shot, aimable up/diagonal) ----------
const BEAM_SPEED := 760.0
const BEAM_COOLDOWN := 0.25
const BEAM_DAMAGE := 16.0
const BEAM_LIFETIME := 0.8
var aim_dir := Vector2.RIGHT
var beam_cd := 0.0
var beam_pressed_prev := false
var beams: Array[Dictionary] = []

# --- missiles: 2nd ranged ability, gates the sealed door + 1-shots tougher
# foes for more dmg than the beam, limited ammo refilled by pickups ---------
const MISSILE_SPEED := 900.0
const MISSILE_COOLDOWN := 0.55
const MISSILE_DAMAGE := 60.0
const MISSILE_LIFETIME := 1.2
const MISSILE_MAX := 5
var has_missiles := false
var missile_count := 0
var missile_cd := 0.0
var missile_pressed_prev := false
var missiles: Array[Dictionary] = []
var missile_pickups: Array[Node2D] = []

# --- ability-gated door + 2nd room + energy tanks (metroidvania structure) -
const ROOM2_RIGHT := 3400.0
const ENERGY_TANK_BONUS := 50.0
var room_right_limit := 0.0
var current_biome := Color(0.33, 0.3, 0.42)
var right_wall_body: StaticBody2D
var door_node: Node2D
var door_pos := Vector2.ZERO
var door_open := false
var energy_tanks: Array[Node2D] = []

# --- morph ball: shrink to roll through a 1-tile crawl gap (classic Metroid
# ability-gate). Rolling is movement-only (no shooting/jumping while balled) -
# routed through the hero FSM as its own 'morph' state. -------------------
const NORMAL_HEIGHT := 34.0
const MORPH_HEIGHT := 16.0
const MORPH_SPEED := 150.0
var has_morph_ball := false
var morph_key_prev := false
var player_col: CollisionShape2D
var player_shape: RectangleShape2D
var ball_visual: Polygon2D
var morph_pickups: Array[Node2D] = []

# --- wall jump: Samus-style wall kick, gated behind its own pickup. Lets the
# hero chain jumps up a narrow two-wall shaft a normal jump can't clear -
# routed through the FSM as its own 'wallslide' state. ----------------------
const WALL_SLIDE_MAX_FALL := 90.0
const WALL_JUMP_VX := 260.0
const WALL_JUMP_VY := -480.0
var has_wall_jump := false
var touching_wall_dir := 0.0   # -1 wall to the left, 1 wall to the right, 0 none
var did_wall_kick_this_frame := false
var wall_jump_pickups: Array[Node2D] = []

# --- combat / AI system -----------------------------------------------------
const ATTACK_COOLDOWN := 0.4
const ATTACK_RANGE := 54.0
const ATTACK_DAMAGE := 32.0
const PLAYER_INVULN_TIME := 0.7
const SPAWN_INTERVAL := 14.0
const MAX_ENEMIES := 10

var player_max_hp := 100.0
var player_hp := player_max_hp
var invuln_timer := 0.0
var attack_cd := 0.0
var attack_fx_timer := 0.0
var attack_pressed_prev := false
var facing_x := 1.0
var kills := 0
var enemies: Array[Dictionary] = []
var enemy_templates: Array[Dictionary] = []
var spawn_timer := SPAWN_INTERVAL
var slash_node: Polygon2D
var spawn_point := Vector2(-120.0, FLOOR_Y - 80.0)

# --- mini-boss encounter (guards room 2): unlike regular foes it also lobs
# ranged bolts from a distance instead of only melee, gets its own HUD name +
# health bar while the fight is live, and leaves a real reward on defeat -
# full heal, bonus missile ammo, and the kill always counts. ---------------
const BOSS_PROJECTILE_SPEED := 300.0
const BOSS_PROJECTILE_COOLDOWN := 1.6
const BOSS_PROJECTILE_DAMAGE := 14.0
var boss_projectiles: Array[Dictionary] = []
var active_boss: Dictionary = {}
var boss_defeated := false
var boss_bar_bg: Polygon2D
var boss_bar_fg: Polygon2D
var boss_name_label: Label

# --- hero finite state machine (idle/run/jump/fall/shoot/hurt/talk) --------
const SHOOT_STATE_TIME := 0.18
const HURT_STATE_TIME := 0.28
const HARD_LAND_SPEED := 420.0
const HERO_SCALE := 0.6
var fsm: StateMachine
var input_x := 0.0
var on_floor := false
var jump_pressed_edge := false
var fire_pressed_edge := false
var talk_pressed_edge := false
var talk_key_prev := false
var did_jump_this_frame := false
var pre_slide_vel_y := 0.0

# --- hero visual juice (squash/stretch/turn), driven by tweens on these ----
var hero_squash_x := 1.0
var hero_squash_y := 1.0
var hero_facing_scale := 1.0

# --- yarn-style dialogue -----------------------------------------------------
const TALK_RANGE := 54.0
var npcs: Array[Dictionary] = []
var yarn_nodes: Dictionary = {}
var yarn_flags: Dictionary = {}
var yarn: YarnRunner
var dialogue_active := false
var dialogue_layer: CanvasLayer
var dialogue_panel: Panel
var dialogue_name_label: Label
var dialogue_text_label: RichTextLabel
var dialogue_hint_label: Label
var dialogue_choice_buttons: Array[Button] = []
var dialogue_full_text := ""
var dialogue_revealed := 0.0
var dialogue_choices_pending: Array = []
var dialogue_continue_prev := false
var talk_prompt_label: Label
var near_npc: Dictionary = {}

const YARN_SOURCE := """
title: Start
---
Guide: Hey there, traveler! Welcome to the ruins.
Guide: Need a hand getting your bearings?
-> Yes, show me the controls
    Guide: Move with A and D, or the arrow keys.
    Guide: Press Space, W or Up to jump - hold it longer to jump higher.
    Guide: Aim with C and fire your beam with Z to blast enemies from afar.
    <<set taught_controls true>>
    <<jump AskMore>>
-> No thanks, I've got it
    Guide: Suit yourself! Watch out for the crystal golems.
    <<jump Bye>>
===

title: AskMore
---
Guide: Anything else you want to know?
-> What about melee attacks?
    Guide: Press X, or click, to slash anything that gets too close.
    <<jump Bye>>
-> What's that sealed door for?
    <<jump DoorTip>>
-> What's with that low crawl gap?
    <<jump MorphTip>>
-> What's that narrow shaft with two walls?
    <<jump WallJumpTip>>
-> What guards the deeper ruins?
    <<jump BossTip>>
-> That's all, thanks!
    <<jump Bye>>
===

title: BossTip
---
Guide: A Demonlord mini-boss lairs past the missile door - big, mean, and patient.
Guide: It won't just charge you - it backs off and lobs magenta bolts from range.
Guide: Close the distance or dodge the bolts, then land your hits when it's forced in melee.
Guide: Beat it and it drops everything: full energy, missiles topped right up.
<<jump Bye>>
===

title: DoorTip
---
Guide: That door is missile-locked - a beam alone won't crack it.
Guide: Find the glowing Missile pickup in this room, then fire with Shift.
Guide: Beyond it lies a deeper, hostile chamber. Energy tanks hide down there too.
<<jump Bye>>
===

title: MorphTip
---
Guide: See that glowing blue orb? That's a Morph Ball.
Guide: Grab it, then press S or Down to curl up and roll.
Guide: Balled up you can squeeze through gaps no biped could fit through.
Guide: There's a cramped tunnel further down the room hiding an energy tank.
<<jump Bye>>
===

title: WallJumpTip
---
Guide: That's a wall-kick shaft - too tall to clear with a single jump.
Guide: Grab the glowing diamond floating near the pit first; it teaches the kick.
Guide: Jump at a wall, and while you're sliding down it, jump again to launch off.
Guide: Chain kicks wall to wall and you'll ride it all the way to the top.
<<jump Bye>>
===

title: Bye
---
Guide: Safe travels! Watch your step near the pit.
===
"""

# ---- Hero state base + concrete states (node-based State pattern) ---------
class HeroState:
	var game  # untyped back-ref to the World2D script instance (duck-typed)
	var machine  # untyped back-ref to the owning StateMachine
	func _init(g, m) -> void:
		game = g
		machine = m
	func enter(_msg: Dictionary) -> void:
		pass
	func exit() -> void:
		pass
	func physics_update(_delta: float) -> void:
		pass
	func handle_input(_event: InputEvent) -> void:
		pass
	func allows_movement() -> bool:
		return true
	func allows_action() -> bool:
		return true
	# faces the hero towards the movement/aim direction, turning with a
	# scale.x tween (through zero) instead of an instant flip_h mirror.
	func _face_and_flip() -> void:
		var aim_x: float = game.aim_dir.x
		var desired: float = game.facing_x
		if absf(game.input_x) > 0.01:
			desired = signf(game.input_x)
		elif absf(aim_x) > 0.01:
			desired = signf(aim_x)
		if desired != 0.0 and desired != game.facing_x:
			game.facing_x = desired
			game._start_turn_tween(desired)
	# grounded<->air one-shot jump feed: coyote-time + jump-buffer are resolved
	# once in _physics_process and exposed here so ANY state can react to it.
	func _maybe_enter_jump() -> bool:
		if game.did_jump_this_frame:
			machine.transition_to(&"jump", {})
			return true
		return false
	# airborne + touching a wall while has_wall_jump is owned -> grab the wall
	# and start sliding down it instead of free-falling; any airborne state can
	# check this the same way they check _maybe_enter_jump().
	func _maybe_enter_wallslide() -> bool:
		if game.has_wall_jump and not game.on_floor and game.touching_wall_dir != 0.0 and game.player.velocity.y >= 0.0:
			machine.transition_to(&"wallslide", {})
			return true
		return false
	# shared grounded-landing juice: squash + dust + optional camera shake.
	func _land(target: StringName) -> void:
		game._hero_land_squash(absf(game.pre_slide_vel_y) >= game.HARD_LAND_SPEED)
		machine.transition_to(target, {})
	func _grounded_target() -> StringName:
		return (&"run" if absf(game.input_x) > 0.01 else &"idle")

class IdleState extends HeroState:
	func enter(_msg: Dictionary) -> void:
		game.hero.play(&"idle")
	func physics_update(_delta: float) -> void:
		_face_and_flip()
		if _maybe_enter_jump():
			return
		if not game.on_floor:
			machine.transition_to(&"fall", {})
			return
		if game.fire_pressed_edge and game.beam_cd <= 0.0:
			machine.transition_to(&"shoot", {"return_state": &"idle"})
			return
		if absf(game.input_x) > 0.01:
			machine.transition_to(&"run", {})

class RunState extends HeroState:
	func enter(_msg: Dictionary) -> void:
		game.hero.play(&"run")
	func physics_update(_delta: float) -> void:
		_face_and_flip()
		if _maybe_enter_jump():
			return
		if not game.on_floor:
			machine.transition_to(&"fall", {})
			return
		if game.fire_pressed_edge and game.beam_cd <= 0.0:
			machine.transition_to(&"shoot", {"return_state": &"run"})
			return
		if absf(game.input_x) <= 0.01:
			machine.transition_to(&"idle", {})

class JumpState extends HeroState:
	func enter(_msg: Dictionary) -> void:
		game.hero.play(&"jump")
		game._hero_jump_squash()
	func physics_update(_delta: float) -> void:
		_face_and_flip()
		if game.fire_pressed_edge and game.beam_cd <= 0.0:
			machine.transition_to(&"shoot", {"return_state": &"jump"})
			return
		if game.on_floor:
			_land(_grounded_target())
		elif game.player.velocity.y >= 0.0:
			if not _maybe_enter_wallslide():
				machine.transition_to(&"fall", {})

class FallState extends HeroState:
	func enter(_msg: Dictionary) -> void:
		game.hero.play(&"fall")
	func physics_update(_delta: float) -> void:
		_face_and_flip()
		if _maybe_enter_jump():
			return
		if _maybe_enter_wallslide():
			return
		if game.fire_pressed_edge and game.beam_cd <= 0.0:
			machine.transition_to(&"shoot", {"return_state": &"fall"})
			return
		if game.on_floor:
			_land(_grounded_target())

class WallSlideState extends HeroState:
	# Samus-style wall kick: sliding down a wall slows the fall, and pressing
	# jump launches the hero away from the wall and upward - chain kicks
	# wall-to-wall to climb a shaft too tall for a single jump.
	func enter(_msg: Dictionary) -> void:
		game.hero.play(&"fall")
		game.facing_x = -game.touching_wall_dir
		game.hero_facing_scale = game.facing_x
	func physics_update(_delta: float) -> void:
		if game.did_wall_kick_this_frame:
			machine.transition_to(&"jump", {})
			return
		if game.on_floor:
			_land(_grounded_target())
			return
		if game.touching_wall_dir == 0.0:
			machine.transition_to(&"fall", {})
			return
		if game.fire_pressed_edge and game.beam_cd <= 0.0:
			machine.transition_to(&"shoot", {"return_state": &"wallslide"})

class ShootState extends HeroState:
	var timer := 0.0
	var return_state: StringName = &"idle"
	func enter(msg: Dictionary) -> void:
		return_state = msg.get("return_state", &"idle")
		timer = game.SHOOT_STATE_TIME
		var dir: Vector2 = game.aim_dir
		game._fire_beam()
		game._hero_shoot_recoil(dir)
		game._spawn_muzzle_flash(game.player.global_position + dir * 20.0 + Vector2(0.0, -6.0), dir)
		game._hero_shoot_pop()
		game.hero.play(&"shoot")
		game.hero.modulate = Color(1.3, 1.3, 1.6)
	func exit() -> void:
		game.hero.modulate = Color(1, 1, 1)
	func physics_update(delta: float) -> void:
		_face_and_flip()
		timer -= delta
		if game.fire_pressed_edge and game.beam_cd <= 0.0:
			var dir: Vector2 = game.aim_dir
			game._fire_beam()
			game._hero_shoot_recoil(dir)
			game._spawn_muzzle_flash(game.player.global_position + dir * 20.0 + Vector2(0.0, -6.0), dir)
			game._hero_shoot_pop()
			timer = game.SHOOT_STATE_TIME
		var finished: bool = timer <= 0.0 and not game.hero.is_playing()
		if finished or timer <= -0.4:
			if not game.on_floor:
				machine.transition_to(&"fall", {})
			else:
				machine.transition_to(_grounded_target(), {})

class HurtState extends HeroState:
	var timer := 0.0
	func allows_movement() -> bool:
		return false
	func allows_action() -> bool:
		return false
	func enter(msg: Dictionary) -> void:
		timer = game.HURT_STATE_TIME
		game.hero.play(&"hurt")
		game._hero_hurt_flash()
		game._hitstop(0.05)
		var kdir: float = msg.get("dir", -game.facing_x)
		game.player.velocity = Vector2(kdir * 220.0, -180.0)
	func physics_update(delta: float) -> void:
		timer -= delta
		if timer <= 0.0:
			if not game.on_floor:
				machine.transition_to(&"fall", {})
			else:
				machine.transition_to(&"idle", {})

class MorphState extends HeroState:
	# movement-only: rolling is allowed, but no shooting/melee/missiles and no
	# jumping while balled up (matches vanilla Metroid before Spring Ball).
	func allows_action() -> bool:
		return false
	func enter(_msg: Dictionary) -> void:
		game._set_morph(true)
	func exit() -> void:
		game._set_morph(false)
	func physics_update(_delta: float) -> void:
		if is_instance_valid(game.ball_visual):
			game.ball_visual.rotation += game.player.velocity.x * _delta * 0.05

class TalkState extends HeroState:
	func allows_movement() -> bool:
		return false
	func allows_action() -> bool:
		return false
	func enter(_msg: Dictionary) -> void:
		game.hero.play(&"idle")
		game.player.velocity = Vector2.ZERO
	func physics_update(_delta: float) -> void:
		game.player.velocity = Vector2.ZERO

class StateMachine:
	var states: Dictionary = {}
	var current: HeroState
	var current_name: StringName = &""
	func add_state(n: StringName, s: HeroState) -> void:
		states[n] = s
	func start(n: StringName) -> void:
		current = states[n]
		current_name = n
		current.enter({})
	func transition_to(n: StringName, msg: Dictionary = {}) -> void:
		if current_name == n:
			return
		if current:
			current.exit()
		current = states[n]
		current_name = n
		current.enter(msg)
	func physics_update(delta: float) -> void:
		if current:
			current.physics_update(delta)
	func handle_input(event: InputEvent) -> void:
		if current:
			current.handle_input(event)

# ---- Yarn-style dialogue parser + runner ------------------------------------
class YarnRunner:
	var nodes: Dictionary = {}
	var flags: Dictionary = {}
	var stack: Array = []
	var pending_choices: Array = []
	var current_speaker := ""
	var current_text := ""
	var on_line: Callable
	var on_choices: Callable
	var on_end: Callable
	func start(node_name: String) -> void:
		if not nodes.has(node_name):
			return
		stack = [{"list": nodes[node_name], "idx": 0}]
		_advance()
	func continue_line() -> void:
		if pending_choices.size() > 0:
			return
		_advance()
	func choose(i: int) -> void:
		if i < 0 or i >= pending_choices.size():
			return
		var branch: Array = pending_choices[i]["branch"]
		pending_choices = []
		stack.append({"list": branch, "idx": 0})
		_advance()
	func _advance() -> void:
		while true:
			if stack.is_empty():
				if on_end.is_valid():
					on_end.call()
				return
			var frame: Dictionary = stack[stack.size() - 1]
			var list: Array = frame["list"]
			var idx: int = frame["idx"]
			if idx >= list.size():
				stack.pop_back()
				continue
			var stmt: Dictionary = list[idx]
			var kind := String(stmt["type"])
			if kind == "line":
				frame["idx"] = idx + 1
				current_speaker = String(stmt["speaker"])
				current_text = String(stmt["text"])
				pending_choices = []
				if on_line.is_valid():
					on_line.call(current_speaker, current_text)
				return
			elif kind == "set":
				flags[String(stmt["flag"])] = stmt["value"]
				frame["idx"] = idx + 1
			elif kind == "jump":
				var target := String(stmt["target"])
				if nodes.has(target):
					stack = [{"list": nodes[target], "idx": 0}]
				else:
					stack.pop_back()
			elif kind == "choice":
				var j := idx
				var opts: Array = []
				while j < list.size() and String(list[j]["type"]) == "choice":
					opts.append(list[j])
					j += 1
				frame["idx"] = j
				if opts.is_empty():
					continue
				pending_choices = opts
				current_speaker = ""
				current_text = ""
				if on_choices.is_valid():
					var texts: Array = []
					for o in opts:
						texts.append(String(o["text"]))
					on_choices.call(texts)
				return
			else:
				frame["idx"] = idx + 1

# ---- Yarn text parser (title/---/=== nodes, -> choices, <<jump>>/<<set>>) --
func _parse_yarn(source: String) -> Dictionary:
	var out: Dictionary = {}
	var lines := source.split("\n")
	var i := 0
	while i < lines.size():
		var trimmed: String = lines[i].strip_edges()
		if trimmed.begins_with("title:"):
			var title := trimmed.substr(6).strip_edges()
			i += 1
			while i < lines.size() and lines[i].strip_edges() != "---":
				i += 1
			i += 1
			var body_lines: Array = []
			while i < lines.size() and lines[i].strip_edges() != "===":
				body_lines.append(lines[i])
				i += 1
			i += 1
			out[title] = _parse_body(body_lines)
		else:
			i += 1
	return out

func _parse_body(lines: Array) -> Array:
	var entries: Array = []
	for raw in lines:
		var rs: String = String(raw).rstrip(" \t")
		if rs.strip_edges() == "":
			continue
		var indent := 0
		while indent < rs.length() and rs[indent] == " ":
			indent += 1
		var text := rs.substr(indent).strip_edges()
		if text.begins_with("//"):
			continue
		entries.append({"indent": indent, "text": text})
	var pos := {"i": 0}
	return _parse_block(entries, pos, -1)

func _parse_block(entries: Array, pos: Dictionary, parent_indent: int) -> Array:
	var result: Array = []
	while int(pos["i"]) < entries.size():
		var e: Dictionary = entries[int(pos["i"])]
		if int(e["indent"]) <= parent_indent:
			break
		var text: String = e["text"]
		if text.begins_with("-> "):
			var choice_indent: int = int(e["indent"])
			pos["i"] = int(pos["i"]) + 1
			var branch := _parse_block(entries, pos, choice_indent)
			result.append({"type": "choice", "text": text.substr(3).strip_edges(), "branch": branch})
		elif text.begins_with("<<") and text.ends_with(">>"):
			var inner := text.trim_prefix("<<").trim_suffix(">>").strip_edges()
			var parts := inner.split(" ", false)
			if parts.size() > 0 and parts[0] == "jump":
				result.append({"type": "jump", "target": (parts[1] if parts.size() > 1 else "")})
			elif parts.size() > 0 and parts[0] == "set":
				result.append({"type": "set", "flag": (parts[1] if parts.size() > 1 else ""), "value": (parts[2] if parts.size() > 2 else "true")})
			pos["i"] = int(pos["i"]) + 1
		else:
			var speaker := ""
			var body_text := text
			var colon := text.find(":")
			if colon > 0:
				speaker = text.substr(0, colon).strip_edges()
				body_text = text.substr(colon + 1).strip_edges()
			result.append({"type": "line", "speaker": speaker, "text": body_text})
			pos["i"] = int(pos["i"]) + 1
	return result

func _ready() -> void:
	print("W2D_READY_START")
	RenderingServer.set_default_clear_color(Color(0.06, 0.07, 0.12))
	content = Node2D.new()
	add_child(content)
	world_layer = Node2D.new()
	content.add_child(world_layer)
	_build_room(Color(0.33, 0.3, 0.42))
	_setup_player()
	_setup_hud()
	_setup_dialogue_ui()
	yarn_nodes = _parse_yarn(YARN_SOURCE)
	yarn = YarnRunner.new()
	yarn.nodes = yarn_nodes
	yarn.flags = yarn_flags
	yarn.on_line = Callable(self, "_on_yarn_line")
	yarn.on_choices = Callable(self, "_on_yarn_choices")
	yarn.on_end = Callable(self, "_on_yarn_end")
	_spawn_guide_npc()
	http = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_on_world)
	print("W2D_READY_DONE")
	if http.request(WORLD_URL) != OK:
		_build(_defaults())

# applies the tweened squash/stretch + turn-flip floats onto the hero sprite
# every rendered frame, so any number of overlapping tweens can drive them
# without fighting each other over AnimatedSprite2D.scale directly.
func _process(_delta: float) -> void:
	if is_instance_valid(hero):
		hero.scale = Vector2(HERO_SCALE * hero_facing_scale * hero_squash_x, HERO_SCALE * hero_squash_y)

func _col(a) -> Color:
	if a is Array and a.size() >= 3:
		return Color(a[0], a[1], a[2])
	return Color(0.6, 0.6, 0.6)

# slices a named clip out of the 0..16 frame range (scaled to however many
# frames actually loaded) with its own speed + loop flag, so each hero state
# reads as a distinct pose/animation instead of one shared 'run' cycle.
func _add_sliced_anim(sf: SpriteFrames, frames: Array, clip: StringName, lo17: int, hi17: int, speed: float, loop: bool) -> void:
	var n := frames.size()
	if n == 0:
		return
	var ratio: float = (float(n - 1) / 16.0) if n > 1 else 0.0
	var a: int = clampi(int(round(float(lo17) * ratio)), 0, n - 1)
	var b: int = clampi(int(round(float(hi17) * ratio)), 0, n - 1)
	if b < a:
		b = a
	sf.add_animation(clip)
	sf.set_animation_speed(clip, speed)
	sf.set_animation_loop(clip, loop)
	for i in range(a, b + 1):
		sf.add_frame(clip, frames[i] as Texture2D)

func _frames_for(char_name: String) -> SpriteFrames:
	if frame_cache.has(char_name):
		return frame_cache[char_name]
	var textures: Array = []
	for i in 17:
		var tex := load("res://char/%s/f%d.png" % [char_name, i]) as Texture2D
		if tex == null:
			break
		textures.append(tex)
	if textures.is_empty():
		for i in 17:
			var t2 := load("res://char/f%d.png" % i) as Texture2D
			if t2 == null:
				break
			textures.append(t2)
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	if textures.is_empty():
		sf.add_animation(&"idle")
		frame_cache[char_name] = sf
		return sf
	# idle: small, slow breathing-ish loop on the first couple of frames
	_add_sliced_anim(sf, textures, &"idle", 0, 2, 5.0, true)
	# run: the full 17-frame cycle, brisk and looping
	_add_sliced_anim(sf, textures, &"run", 0, 16, 16.0, true)
	# jump: short rising/anticipation burst, holds its last frame once it ends
	_add_sliced_anim(sf, textures, &"jump", 3, 5, 13.0, false)
	# fall: a single held descending-looking frame
	_add_sliced_anim(sf, textures, &"fall", 10, 10, 1.0, false)
	# shoot: quick non-looping muzzle burst
	_add_sliced_anim(sf, textures, &"shoot", 6, 9, 22.0, false)
	# hurt: short non-looping flinch
	_add_sliced_anim(sf, textures, &"hurt", 12, 13, 9.0, false)
	frame_cache[char_name] = sf
	return sf

func _rigfx(char_name: String, sc := 0.55) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = _frames_for(char_name)
	var start_clip: StringName = (&"run" if s.sprite_frames.has_animation(&"run") else &"idle")
	s.animation = start_clip
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(sc, sc)
	s.play(start_clip)
	return s

func _circle(radius: float, color: Color, n := 18) -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in n:
		pts.append(Vector2(cos(TAU * i / n), sin(TAU * i / n)) * radius)
	p.polygon = pts
	p.color = color
	return p

func _box(w: float, h: float, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(-w / 2, -h / 2), Vector2(w / 2, -h / 2), Vector2(w / 2, h / 2), Vector2(-w / 2, h / 2)])
	p.color = color
	return p

func _diamond(r: float, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(0, -r), Vector2(r * 0.7, 0), Vector2(0, r), Vector2(-r * 0.7, 0)])
	p.color = color
	return p

func _wlabel(pos: Vector2, text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos + Vector2(-60, -46)
	l.size = Vector2(120, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_font_size_override("font_size", 16)
	world_layer.add_child(l)

# --- room / platform construction -------------------------------------------

func _add_static_rect(rect: Rect2, color: Color, is_ground: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	body.add_child(col)
	var vis := _box(rect.size.x, rect.size.y, color)
	body.add_child(vis)
	world_layer.add_child(body)
	solid_rects.append(rect)
	if is_ground:
		ground_rects.append(rect)
	return body

func _spawn_missile_pickup(pos: Vector2) -> void:
	var glow := _circle(22.0, Color(1.0, 0.6, 0.2, 0.25), 14)
	glow.position = pos
	world_layer.add_child(glow)
	var node := _diamond(14.0, Color(1.0, 0.55, 0.15))
	node.position = pos
	world_layer.add_child(node)
	_wlabel(pos + Vector2(0.0, -28.0), "MISSILE", Color(1.0, 0.7, 0.35))
	missile_pickups.append(node)

func _spawn_morph_pickup(pos: Vector2) -> void:
	var glow := _circle(20.0, Color(0.5, 0.95, 1.0, 0.25), 14)
	glow.position = pos
	world_layer.add_child(glow)
	var node := _circle(12.0, Color(0.4, 0.9, 1.0), 12)
	node.position = pos
	world_layer.add_child(node)
	_wlabel(pos + Vector2(0.0, -28.0), "MORPH BALL", Color(0.55, 0.95, 1.0))
	morph_pickups.append(node)

func _spawn_walljump_pickup(pos: Vector2) -> void:
	var glow := _circle(20.0, Color(1.0, 0.85, 0.3, 0.25), 14)
	glow.position = pos
	world_layer.add_child(glow)
	var node := _diamond(13.0, Color(1.0, 0.8, 0.25))
	node.position = pos
	world_layer.add_child(node)
	_wlabel(pos + Vector2(0.0, -28.0), "WALL JUMP", Color(1.0, 0.85, 0.4))
	wall_jump_pickups.append(node)

func _spawn_energy_tank(pos: Vector2) -> void:
	var node := _box(20.0, 26.0, Color(0.3, 1.0, 0.4))
	node.position = pos
	world_layer.add_child(node)
	_wlabel(pos + Vector2(0.0, -32.0), "ENERGY TANK", Color(0.5, 1.0, 0.6))
	energy_tanks.append(node)

# opens the missile-gated door: tears down the room-1 right wall and grows a
# second chamber (new biome tint, a harder enemy, an energy tank reward).
# called either live (a missile hits the door) or silently while rebuilding
# the room after a webhook reload, if the door was already opened this run.
func _open_room2(biome: Color, silent: bool = false) -> void:
	door_open = true
	if is_instance_valid(right_wall_body):
		right_wall_body.queue_free()
	if is_instance_valid(door_node):
		door_node.queue_free()
	var floor_col2 := biome.lightened(0.18).darkened(0.05)
	var ledge_col2 := biome.lightened(0.32)
	var gap_start := ROOM_RIGHT + 100.0
	_add_static_rect(Rect2(Vector2(gap_start, FLOOR_Y), Vector2(ROOM2_RIGHT - gap_start + 100.0, 60.0)), floor_col2, true)
	_add_static_rect(Rect2(Vector2(gap_start + 160.0, 300.0), Vector2(160.0, 20.0)), ledge_col2, true)
	_add_static_rect(Rect2(Vector2(gap_start + 420.0, 220.0), Vector2(180.0, 20.0)), ledge_col2, true)
	_add_static_rect(Rect2(Vector2(gap_start + 700.0, 320.0), Vector2(200.0, 20.0)), ledge_col2, true)
	_add_static_rect(Rect2(Vector2(ROOM2_RIGHT + 100.0, FLOOR_Y - 1400.0), Vector2(40.0, 1460.0)), floor_col2.darkened(0.25), false)
	_spawn_energy_tank(Vector2(gap_start + 460.0, 190.0))
	# mini-boss guarding the deeper chamber
	if not boss_defeated:
		_spawn_enemy_node({"char": "demonlord", "hp": 260.0, "damage": 16.0, "speed": 55.0,
			"aggro": 340.0, "attack_range": 60.0, "patrol_radius": 160.0, "is_boss": true},
			Vector2(gap_start + 760.0, FLOOR_Y - 20.0))
	room_right_limit = ROOM2_RIGHT
	if cam:
		_apply_cam_limits()
	if not silent:
		_camera_shake(0.3, 6.0)
		if banner:
			banner.text = "The missile door grinds open - deeper ruins await!"

func _build_room(biome: Color) -> void:
	for c in world_layer.get_children():
		c.queue_free()
	ground_rects.clear()
	solid_rects.clear()
	missile_pickups.clear()
	energy_tanks.clear()
	morph_pickups.clear()
	wall_jump_pickups.clear()
	current_biome = biome
	room_right_limit = ROOM_RIGHT
	var floor_col := biome.darkened(0.15)
	var ledge_col := biome.lightened(0.1)
	# floor split by one pit gap, to force a real jump over a hazard
	_add_static_rect(Rect2(Vector2(ROOM_LEFT - 100.0, FLOOR_Y), Vector2(1000.0, 60.0)), floor_col, true)
	_add_static_rect(Rect2(Vector2(1120.0, FLOOR_Y), Vector2(ROOM_RIGHT - 1120.0 + 100.0, 60.0)), floor_col, true)
	# ascending stair platforms teaching the jump arc
	_add_static_rect(Rect2(Vector2(260.0, 330.0), Vector2(140.0, 20.0)), ledge_col, true)
	_add_static_rect(Rect2(Vector2(470.0, 270.0), Vector2(140.0, 20.0)), ledge_col, true)
	_add_static_rect(Rect2(Vector2(690.0, 210.0), Vector2(140.0, 20.0)), ledge_col, true)
	_add_static_rect(Rect2(Vector2(900.0, 300.0), Vector2(160.0, 20.0)), ledge_col, true)
	# floating island over the pit, requires a running jump
	_add_static_rect(Rect2(Vector2(1150.0, 340.0), Vector2(220.0, 20.0)), ledge_col, true)
	# elevated ledge toward the far wall, leading to the missile-gated door
	_add_static_rect(Rect2(Vector2(1550.0, 260.0), Vector2(260.0, 20.0)), ledge_col, true)
	# missile ability pickup, sitting on the stair arc -> first upgrade
	_spawn_missile_pickup(Vector2(540.0, 240.0))
	# morph ball pickup, sitting in the open near the start -> second upgrade,
	# used immediately below to gate a low crawl tunnel further down the room
	_spawn_morph_pickup(Vector2(90.0, FLOOR_Y - 20.0))
	# a low ceiling slab over the floor creates a 1-tile crawl gap that a
	# normal-height body cannot pass through - only a morphed ball fits -
	# gating an energy tank stashed inside the tunnel (ability-gated reward)
	_add_static_rect(Rect2(Vector2(1950.0, FLOOR_Y - 340.0), Vector2(150.0, 340.0 - (NORMAL_HEIGHT - MORPH_HEIGHT) - 6.0)), ledge_col.darkened(0.1), false)
	_wlabel(Vector2(2025.0, FLOOR_Y - 360.0), "CRAWL GAP", Color(0.6, 0.95, 1.0))
	_spawn_energy_tank(Vector2(2025.0, FLOOR_Y - 32.0))
	# wall-jump shaft: two facing walls close enough to kick between; the
	# ability pickup floats over the floating island below, and the only way
	# up this narrow shaft is chaining wall kicks (ability-gated vertical
	# reward, same progression idea as the missile door / morph crawl gap).
	var shaft_x := 1400.0
	_spawn_walljump_pickup(Vector2(1260.0, 310.0))
	_add_static_rect(Rect2(Vector2(shaft_x, FLOOR_Y - 420.0), Vector2(20.0, 420.0)), ledge_col.darkened(0.15), false)
	_add_static_rect(Rect2(Vector2(shaft_x + 84.0, FLOOR_Y - 420.0), Vector2(20.0, 420.0)), ledge_col.darkened(0.15), false)
	_add_static_rect(Rect2(Vector2(shaft_x - 30.0, FLOOR_Y - 440.0), Vector2(164.0, 20.0)), ledge_col, true)
	_wlabel(Vector2(shaft_x + 52.0, FLOOR_Y - 468.0), "WALL-KICK SHAFT", Color(1.0, 0.85, 0.4))
	_spawn_energy_tank(Vector2(shaft_x + 52.0, FLOOR_Y - 455.0))
	# left containment wall; the right wall doubles as a MISSILE-GATED DOOR,
	# shot open with the missile ability to reveal room 2 (see _open_room2)
	_add_static_rect(Rect2(Vector2(ROOM_LEFT - 140.0, FLOOR_Y - 1400.0), Vector2(40.0, 1460.0)), floor_col.darkened(0.2), false)
	right_wall_body = _add_static_rect(Rect2(Vector2(ROOM_RIGHT + 100.0, FLOOR_Y - 1400.0), Vector2(40.0, 1460.0)), floor_col.darkened(0.2), false)
	door_pos = Vector2(ROOM_RIGHT + 80.0, FLOOR_Y - 35.0)
	door_node = _box(18.0, 70.0, Color(0.9, 0.55, 0.15, 0.9))
	door_node.position = door_pos
	world_layer.add_child(door_node)
	_wlabel(door_pos + Vector2(0.0, -55.0), "MISSILE DOOR", Color(1.0, 0.7, 0.3))
	if door_open:
		_open_room2(biome, true)
	if cam:
		_apply_cam_limits()

func _apply_cam_limits() -> void:
	cam.limit_left = int(ROOM_LEFT - 140.0)
	cam.limit_right = int(room_right_limit + 140.0)
	cam.limit_top = -2000
	cam.limit_bottom = int(FLOOR_Y + 80.0)

# returns a standable point {x, y} snapped onto the nearest ground platform
func _ground_at(x: float) -> Vector2:
	if ground_rects.is_empty():
		return Vector2(x, FLOOR_Y)
	var best := ground_rects[0]
	var best_contains := false
	var best_dist := INF
	for r in ground_rects:
		if x >= r.position.x and x <= r.position.x + r.size.x:
			if not best_contains or r.position.y < best.position.y:
				best = r
				best_contains = true
		elif not best_contains:
			var d: float = min(absf(x - r.position.x), absf(x - (r.position.x + r.size.x)))
			if d < best_dist:
				best_dist = d
				best = r
	var cx := clamp(x, best.position.x + 6.0, best.position.x + best.size.x - 6.0)
	return Vector2(cx, best.position.y)

func _defaults() -> Dictionary:
	return {"hero": "mantis", "size": 240,
		"env": {"ground": [0.33, 0.3, 0.42]}, "entities": [], "signs": [], "message": "rigfx world"}

func _on_world(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	print("W2D_WORLD code=", code, " bytes=", body.size())
	var data := _defaults()
	if code == 200:
		var j = JSON.parse_string(body.get_string_from_utf8())
		if j is Dictionary:
			data = j
	_build(data)

func _entity(e: Dictionary, size: float) -> void:
	var raw_x := clamp(float(e.get("pos", [0, 0])[0]), -size, size)
	var t: float = (raw_x + size) / max(1.0, size * 2.0)
	var room_x: float = lerp(ROOM_LEFT + 60.0, ROOM_RIGHT - 60.0, t)
	var ground := _ground_at(room_x)
	var kind := String(e.get("kind", "pillar"))
	var color := _col(e.get("color", [0.8, 0.7, 0.3]))
	var pos := ground
	if kind == "campfire":
		pos.y -= 10.0
		var glow := _circle(40, Color(1.0, 0.6, 0.1, 0.25), 20)
		glow.position = pos; world_layer.add_child(glow)
		var fire := _circle(12, Color(1.0, 0.55, 0.1), 14)
		fire.position = pos; world_layer.add_child(fire)
	elif kind == "crystal":
		pos.y -= 16.0
		var d := _diamond(22, color); d.position = pos; world_layer.add_child(d)
	elif kind == "coin":
		pos.y -= 10.0
		var c := _circle(10, Color(1.0, 0.84, 0.2), 16)
		c.position = pos; world_layer.add_child(c)
		coins.append(c)
	elif kind == "npc":
		pos.y -= 20.0
		var cname := String(e.get("char", "knight"))
		var spr := _rigfx(cname, 0.5)
		spr.position = pos
		world_layer.add_child(spr)
		npcs.append({"root": spr, "dialogue": String(e.get("dialogue", "Start"))})
	elif kind == "enemy":
		pos.y -= 20.0
		_spawn_enemy_node(e, pos)
	else:
		var hgt := clamp(float(e.get("height", 8)), 2.0, 20.0)
		pos.y -= hgt * 2.5
		var pil := _box(26, hgt * 5.0, color)
		pil.position = pos; world_layer.add_child(pil)
	if e.has("label"):
		_wlabel(pos, String(e["label"]), Color(1, 1, 0.8))

func _spawn_enemy_node(e: Dictionary, pos: Vector2) -> void:
	var cname := String(e.get("char", "demonlord"))
	var is_boss := bool(e.get("is_boss", false))
	var root := Node2D.new()
	root.position = pos
	world_layer.add_child(root)
	var spr := _rigfx(cname, 0.78 if is_boss else 0.5)
	spr.modulate = Color(1.0, 0.45, 0.85) if is_boss else Color(1.0, 0.65, 0.65)
	root.add_child(spr)
	var bar_w := 64.0 if is_boss else 40.0
	var bar_y := -66.0 if is_boss else -42.0
	var bar_bg := _box(bar_w, 6.0, Color(0.1, 0.1, 0.1, 0.8))
	bar_bg.position = Vector2(0, bar_y)
	root.add_child(bar_bg)
	var bar_fg := _box(bar_w - 2.0, 4.0, Color(0.9, 0.2, 0.2))
	bar_fg.position = Vector2(0, bar_y)
	root.add_child(bar_fg)
	if is_boss:
		_wlabel(pos + Vector2(0.0, bar_y - 16.0), "MINI-BOSS", Color(1.0, 0.55, 0.95))
	var stat := {
		"root": root, "spr": spr, "bar_fg": bar_fg, "bar_w": bar_w - 2.0,
		"hp": clamp(float(e.get("hp", 60.0)), 1.0, 2000.0),
		"max_hp": clamp(float(e.get("hp", 60.0)), 1.0, 2000.0),
		"damage": float(e.get("damage", 8.0)),
		"speed": float(e.get("speed", 70.0)),
		"aggro": float(e.get("aggro", 260.0)),
		"attack_range": float(e.get("attack_range", 42.0)),
		"patrol_radius": float(e.get("patrol_radius", 120.0)),
		"home": pos,
		"patrol_dir": 1.0,
		"patrol_wait": 0.0,
		"state": "patrol",
		"attack_cd": 0.0,
		"proj_cd": 0.0,
		"char": cname,
		"is_boss": is_boss,
	}
	enemies.append(stat)
	if is_boss:
		active_boss = stat
		if boss_name_label:
			boss_name_label.visible = true
			boss_bar_bg.visible = true
			boss_bar_fg.visible = true
		if banner:
			banner.text = "MINI-BOSS: the Demonlord blocks the way - watch for its ranged bolts!"
	elif enemy_templates.size() < 8:
		enemy_templates.append(stat.duplicate())

func _spawn_hit_fx(pos: Vector2, color: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = true
	p.one_shot = true
	p.amount = 12
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 150.0
	p.scale_amount_min = 1.4
	p.scale_amount_max = 2.4
	p.color = color
	p.gravity = Vector2(0, 260)
	world_layer.add_child(p)
	var t := Timer.new()
	t.wait_time = p.lifetime + 0.25
	t.one_shot = true
	p.add_child(t)
	t.timeout.connect(p.queue_free)
	t.start()

func _damage_enemy(stat: Dictionary, amount: float) -> void:
	if not is_instance_valid(stat["root"]):
		return
	stat["hp"] = float(stat["hp"]) - amount
	var frac := clamp(float(stat["hp"]) / float(stat["max_hp"]), 0.0, 1.0)
	var half_w: float = float(stat.get("bar_w", 38.0)) * 0.5
	var bar_fg: Polygon2D = stat["bar_fg"]
	bar_fg.polygon = PackedVector2Array([
		Vector2(-half_w, -2), Vector2(-half_w + half_w * 2.0 * frac, -2),
		Vector2(-half_w + half_w * 2.0 * frac, 2), Vector2(-half_w, 2)])
	var is_boss := bool(stat.get("is_boss", false))
	var base_mod := Color(1.0, 0.45, 0.85) if is_boss else Color(1.0, 0.65, 0.65)
	var spr: AnimatedSprite2D = stat["spr"]
	spr.modulate = Color(1.0, 1.0, 1.0)
	_spawn_hit_fx(stat["root"].global_position, Color(1.0, 0.2, 0.1))
	var flash_tw := create_tween()
	flash_tw.tween_property(spr, "modulate", base_mod, 0.2)
	if is_boss and boss_bar_fg:
		boss_bar_fg.polygon = PackedVector2Array([
			Vector2(-157.0, -5), Vector2(-157.0 + 314.0 * frac, -5),
			Vector2(-157.0 + 314.0 * frac, 5), Vector2(-157.0, 5)])
	if float(stat["hp"]) <= 0.0:
		_kill_enemy(stat)

func _kill_enemy(stat: Dictionary) -> void:
	var pos: Vector2 = stat["root"].global_position
	var is_boss := bool(stat.get("is_boss", false))
	_spawn_hit_fx(pos, Color(1.0, 0.8, 0.2))
	stat["root"].queue_free()
	enemies.erase(stat)
	kills += 1
	score += (25 if is_boss else 3)
	var c := _circle(10, Color(1.0, 0.84, 0.2), 16)
	c.position = pos
	world_layer.add_child(c)
	coins.append(c)
	if is_boss:
		# real mini-boss reward: full heal, missile ammo topped up (and the
		# launcher granted for free if it somehow wasn't found yet), plus the
		# HUD boss bar/name retire and the fight never respawns this run.
		boss_defeated = true
		active_boss = {}
		if boss_name_label:
			boss_name_label.visible = false
			boss_bar_bg.visible = false
			boss_bar_fg.visible = false
		player_hp = player_max_hp
		has_missiles = true
		missile_count = MISSILE_MAX
		_camera_shake(0.35, 7.0)
		if banner:
			banner.text = "Mini-boss defeated! The Demonlord falls - energy and missiles replenished."

func _damage_player(amount: float, attacker_pos: Vector2 = Vector2.INF) -> void:
	if invuln_timer > 0.0 or fsm.current_name == &"talk":
		return
	player_hp = max(0.0, player_hp - amount)
	invuln_timer = PLAYER_INVULN_TIME
	# flash/knockback/hitstop juice all live in HurtState.enter() now, so hurt
	# always reads the same regardless of who/what called _damage_player.
	var kdir := -facing_x
	if attacker_pos != Vector2.INF:
		kdir = signf(player.global_position.x - attacker_pos.x)
		if kdir == 0.0:
			kdir = -facing_x
	fsm.transition_to(&"hurt", {"dir": kdir})
	if player_hp <= 0.0:
		_respawn_player()

func _respawn_player() -> void:
	player.global_position = spawn_point
	player.velocity = Vector2.ZERO
	player_hp = player_max_hp
	invuln_timer = PLAYER_INVULN_TIME * 2.0
	Engine.time_scale = 1.0
	hero.modulate = Color(1, 1, 1)
	hero.position = Vector2.ZERO
	hero_squash_x = 1.0
	hero_squash_y = 1.0
	hero_facing_scale = signf(facing_x) if facing_x != 0.0 else 1.0
	if cam:
		cam.offset = Vector2.ZERO
	if fsm:
		fsm.current_name = &""
		fsm.transition_to(&"idle", {})

# --- hero visual juice helpers (squash/stretch, turn-flip, hitstop, fx) ----

func _start_turn_tween(target_sign: float) -> void:
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "hero_facing_scale", target_sign, 0.1)

func _hero_jump_squash() -> void:
	hero_squash_x = 1.0
	hero_squash_y = 1.0
	var tw := create_tween()
	tw.tween_property(self, "hero_squash_y", 0.7, 0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "hero_squash_x", 1.25, 0.05)
	tw.tween_property(self, "hero_squash_y", 1.3, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "hero_squash_x", 0.85, 0.12)
	tw.tween_property(self, "hero_squash_y", 1.0, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "hero_squash_x", 1.0, 0.18)

func _hero_land_squash(hard: bool) -> void:
	hero_squash_x = 1.0
	hero_squash_y = 1.0
	var tw := create_tween()
	tw.tween_property(self, "hero_squash_y", (0.6 if hard else 0.72), 0.06).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "hero_squash_x", (1.32 if hard else 1.2), 0.06)
	tw.tween_property(self, "hero_squash_y", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "hero_squash_x", 1.0, 0.16)
	if is_instance_valid(player):
		_spawn_dust_fx(player.global_position + Vector2(0.0, 16.0))
	if hard:
		_camera_shake(0.18, 5.0)

func _hero_shoot_recoil(dir: Vector2) -> void:
	hero.position = -dir * 4.0
	var tw := create_tween()
	tw.tween_property(hero, "position", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _hero_shoot_pop() -> void:
	hero_squash_x = 1.12
	hero_squash_y = 0.9
	var tw := create_tween()
	tw.tween_property(self, "hero_squash_x", 1.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "hero_squash_y", 1.0, 0.1)

func _hero_hurt_flash() -> void:
	hero.modulate = Color(2.0, 2.0, 2.0)
	var tw := create_tween()
	tw.tween_property(hero, "modulate", Color(1.5, 0.35, 0.35), 0.05)
	tw.tween_property(hero, "modulate", Color(1, 1, 1), 0.2)

func _hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	var t := get_tree().create_timer(duration, true, false, true)
	t.timeout.connect(func() -> void: Engine.time_scale = 1.0)

func _spawn_dust_fx(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = true
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.3
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.8
	p.color = Color(0.85, 0.8, 0.7, 0.6)
	p.gravity = Vector2(0.0, 140.0)
	world_layer.add_child(p)
	var t := Timer.new()
	t.wait_time = p.lifetime + 0.25
	t.one_shot = true
	p.add_child(t)
	t.timeout.connect(p.queue_free)
	t.start()

func _spawn_muzzle_flash(pos: Vector2, dir: Vector2) -> void:
	var p := _circle(8.0, Color(1.0, 1.0, 0.6, 0.9), 10)
	p.position = pos
	p.rotation = dir.angle()
	world_layer.add_child(p)
	var tw := create_tween()
	tw.tween_property(p, "scale", Vector2(2.0, 2.0), 0.08)
	tw.parallel().tween_property(p, "modulate:a", 0.0, 0.08)
	tw.tween_callback(p.queue_free)

func _camera_shake(duration: float, strength: float) -> void:
	if cam == null:
		return
	var tw := create_tween()
	var steps: int = maxi(1, int(duration / 0.02))
	for i in steps:
		var falloff: float = 1.0 - (float(i) / float(steps))
		var s: float = strength * falloff
		var off := Vector2(rng.randf_range(-s, s), rng.randf_range(-s, s))
		tw.tween_property(cam, "offset", off, 0.02)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.02)

func _fire_beam() -> void:
	beam_cd = BEAM_COOLDOWN
	var dir := aim_dir
	var start: Vector2 = player.global_position + dir * 20.0 + Vector2(0.0, -6.0)
	var node: Polygon2D
	if absf(dir.y) > 0.6 and absf(dir.x) < 0.4:
		node = _diamond(8.0, Color(0.3, 1.0, 0.9))
	else:
		node = _box(14.0, 6.0, Color(0.3, 1.0, 0.9))
	node.rotation = dir.angle()
	node.position = start
	world_layer.add_child(node)
	beams.append({"node": node, "dir": dir, "t": 0.0, "pos": start})

func _update_beams(delta: float) -> void:
	for i in range(beams.size() - 1, -1, -1):
		var b: Dictionary = beams[i]
		b["t"] = float(b["t"]) + delta
		var pos: Vector2 = b["pos"] + (b["dir"] as Vector2) * BEAM_SPEED * delta
		b["pos"] = pos
		var node = b["node"]
		if not is_instance_valid(node):
			beams.remove_at(i)
			continue
		(node as Node2D).position = pos
		var hit := false
		for stat in enemies.duplicate():
			if not is_instance_valid(stat["root"]):
				continue
			if pos.distance_to(stat["root"].global_position) < 26.0:
				_damage_enemy(stat, BEAM_DAMAGE)
				hit = true
				break
		var blocked := false
		if not hit:
			for r in solid_rects:
				if r.has_point(pos):
					blocked = true
					break
		if hit or blocked or float(b["t"]) > BEAM_LIFETIME:
			(node as Node2D).queue_free()
			beams.remove_at(i)

# --- missiles: stronger limited-ammo shot; also the key that unlocks the
# missile-gated door into room 2 (classic Metroid ability-gate progression)
func _fire_missile() -> void:
	missile_count -= 1
	missile_cd = MISSILE_COOLDOWN
	var dir := aim_dir
	var start: Vector2 = player.global_position + dir * 20.0 + Vector2(0.0, -6.0)
	var node := _box(18.0, 8.0, Color(1.0, 0.5, 0.15))
	node.rotation = dir.angle()
	node.position = start
	world_layer.add_child(node)
	_spawn_muzzle_flash(start, dir)
	_camera_shake(0.08, 2.0)
	missiles.append({"node": node, "dir": dir, "t": 0.0, "pos": start})

func _update_missiles(delta: float) -> void:
	for i in range(missiles.size() - 1, -1, -1):
		var m: Dictionary = missiles[i]
		m["t"] = float(m["t"]) + delta
		var pos: Vector2 = m["pos"] + (m["dir"] as Vector2) * MISSILE_SPEED * delta
		m["pos"] = pos
		var node = m["node"]
		if not is_instance_valid(node):
			missiles.remove_at(i)
			continue
		(node as Node2D).position = pos
		var hit := false
		for stat in enemies.duplicate():
			if not is_instance_valid(stat["root"]):
				continue
			if pos.distance_to(stat["root"].global_position) < 30.0:
				_damage_enemy(stat, MISSILE_DAMAGE)
				hit = true
				break
		if not hit and not door_open and pos.distance_to(door_pos) < 40.0:
			_open_room2(current_biome)
			hit = true
		var blocked := false
		if not hit:
			for r in solid_rects:
				if r.has_point(pos):
					blocked = true
					break
		if hit or blocked or float(m["t"]) > MISSILE_LIFETIME:
			_spawn_hit_fx(pos, Color(1.0, 0.6, 0.2))
			(node as Node2D).queue_free()
			missiles.remove_at(i)

# mini-boss ranged bolt: a slow homing-ish straight shot aimed at the player's
# position at fire time (not true homing), telegraphed by a bright magenta
# glow so it reads clearly as a dodgeable projectile, not a hitscan.
func _fire_boss_projectile(from: Vector2, target: Vector2) -> void:
	var dir := (target - from).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.LEFT
	var node := _circle(10.0, Color(1.0, 0.25, 0.75), 12)
	node.position = from
	world_layer.add_child(node)
	boss_projectiles.append({"node": node, "dir": dir, "t": 0.0, "pos": from})

func _update_boss_projectiles(delta: float) -> void:
	for i in range(boss_projectiles.size() - 1, -1, -1):
		var b: Dictionary = boss_projectiles[i]
		b["t"] = float(b["t"]) + delta
		var pos: Vector2 = b["pos"] + (b["dir"] as Vector2) * BOSS_PROJECTILE_SPEED * delta
		b["pos"] = pos
		var node = b["node"]
		if not is_instance_valid(node):
			boss_projectiles.remove_at(i)
			continue
		(node as Node2D).position = pos
		var hit := false
		if is_instance_valid(player) and pos.distance_to(player.global_position) < 20.0:
			_damage_player(BOSS_PROJECTILE_DAMAGE, pos)
			hit = true
		var blocked := false
		if not hit:
			for r in solid_rects:
				if r.has_point(pos):
					blocked = true
					break
		if hit or blocked or float(b["t"]) > 2.2:
			if blocked:
				_spawn_hit_fx(pos, Color(1.0, 0.25, 0.75))
			(node as Node2D).queue_free()
			boss_projectiles.remove_at(i)

func _try_attack() -> void:
	attack_cd = ATTACK_COOLDOWN
	attack_fx_timer = 0.15
	var pp := player.global_position
	for stat in enemies.duplicate():
		if not is_instance_valid(stat["root"]):
			continue
		var to_enemy: Vector2 = stat["root"].global_position - pp
		var dist := to_enemy.length()
		if dist <= ATTACK_RANGE and (dist < 1.0 or sign(to_enemy.x) == sign(facing_x) or dist < 20.0):
			_damage_enemy(stat, ATTACK_DAMAGE)

func _update_enemies(delta: float) -> void:
	var pp := player.global_position
	for stat in enemies.duplicate():
		if not is_instance_valid(stat["root"]):
			enemies.erase(stat)
			continue
		var root: Node2D = stat["root"]
		var to_player: Vector2 = pp - root.global_position
		var dist_x := absf(to_player.x)
		var aggro := float(stat["aggro"])
		var atk_range := float(stat["attack_range"])
		var spd := float(stat["speed"])
		stat["attack_cd"] = max(0.0, float(stat["attack_cd"]) - delta)
		stat["proj_cd"] = max(0.0, float(stat.get("proj_cd", 0.0)) - delta)
		if dist_x < aggro:
			stat["state"] = "chase"
		elif dist_x > aggro * 1.6:
			stat["state"] = "patrol"
		var new_x := root.position.x
		var spr2: AnimatedSprite2D = stat["spr"]
		var is_boss := bool(stat.get("is_boss", false))
		if stat["state"] == "chase":
			if is_boss and dist_x < aggro and dist_x > atk_range * 1.1 and float(stat["proj_cd"]) <= 0.0:
				# mini-boss keeps its distance and lobs ranged bolts instead of
				# only chasing in for melee like a regular enemy would.
				stat["proj_cd"] = BOSS_PROJECTILE_COOLDOWN
				_fire_boss_projectile(root.global_position + Vector2(0.0, -14.0), pp)
			elif dist_x > atk_range * 0.8:
				new_x += signf(to_player.x) * spd * (0.6 if is_boss else 1.0) * delta
			elif float(stat["attack_cd"]) <= 0.0:
				stat["attack_cd"] = 1.1
				_damage_player(float(stat["damage"]), root.global_position)
			spr2.flip_h = to_player.x < 0.0
		else:
			var home: Vector2 = stat["home"]
			var pr := float(stat["patrol_radius"])
			new_x += float(stat["patrol_dir"]) * spd * 0.35 * delta
			if absf(new_x - home.x) > pr:
				stat["patrol_dir"] = -float(stat["patrol_dir"])
			spr2.flip_h = float(stat["patrol_dir"]) < 0.0
		var ground := _ground_at(new_x)
		root.position = Vector2(ground.x, ground.y - 20.0)

func _spawn_wild_enemy() -> void:
	if enemies.size() >= MAX_ENEMIES:
		return
	var offset := rng.randf_range(300.0, 700.0) * (1.0 if rng.randf() > 0.5 else -1.0)
	var x := clamp(player.global_position.x + offset, ROOM_LEFT, room_right_limit)
	var ground := _ground_at(x)
	var pos := Vector2(ground.x, ground.y - 20.0)
	var tmpl := {}
	if enemy_templates.size() > 0:
		tmpl = enemy_templates[rng.randi() % enemy_templates.size()]
	var e := {
		"char": tmpl.get("char", "imp"),
		"hp": tmpl.get("max_hp", 50.0),
		"damage": tmpl.get("damage", 8.0),
		"speed": tmpl.get("speed", 70.0),
		"aggro": tmpl.get("aggro", 260.0),
		"attack_range": tmpl.get("attack_range", 42.0),
		"patrol_radius": tmpl.get("patrol_radius", 120.0),
	}
	_spawn_enemy_node(e, pos)

func _build(data: Dictionary) -> void:
	if dialogue_active:
		dialogue_active = false
		if dialogue_panel:
			dialogue_panel.visible = false
	for c in world_layer.get_children():
		c.queue_free()
	coins.clear()
	enemies.clear()
	enemy_templates.clear()
	npcs.clear()
	boss_projectiles.clear()
	active_boss = {}
	if boss_name_label:
		boss_name_label.visible = false
		boss_bar_bg.visible = false
		boss_bar_fg.visible = false
	var env_d: Dictionary = data.get("env", {})
	var biome := Color(0.33, 0.3, 0.42)
	if env_d.has("ground"):
		biome = _col(env_d["ground"])
	RenderingServer.set_default_clear_color(biome.darkened(0.6))
	_build_room(biome)
	_spawn_guide_npc()
	var size := clamp(float(data.get("size", 240)), 80.0, 400.0)
	rng.seed = int(data.get("seed", 1337))
	if data.has("hero"):
		hero.sprite_frames = _frames_for(String(data["hero"]))
		hero.play(&"idle")
	var ents = data.get("entities", [])
	for idx in min(ents.size(), 40):
		if ents[idx] is Dictionary: _entity(ents[idx], size)
	for s in data.get("signs", []):
		if s is Dictionary:
			var sx := clamp(float(s.get("pos", [0, 0])[0]), -size, size)
			var t: float = (sx + size) / max(1.0, size * 2.0)
			var room_x: float = lerp(ROOM_LEFT + 60.0, ROOM_RIGHT - 60.0, t)
			var ground := _ground_at(room_x)
			_wlabel(Vector2(ground.x, ground.y - 40.0), String(s.get("text", "?")), Color(1, 0.9, 0.5))
	if banner:
		banner.text = String(data.get("message", "rigfx world"))
	player.global_position = spawn_point
	player.velocity = Vector2.ZERO
	if fsm:
		fsm.current_name = &""
		fsm.transition_to(&"idle", {})

func _setup_player() -> void:
	player = CharacterBody2D.new()
	var col := CollisionShape2D.new()
	var cs := RectangleShape2D.new()
	cs.size = Vector2(18.0, NORMAL_HEIGHT)
	col.shape = cs
	player.add_child(col)
	player_col = col
	player_shape = cs
	hero = _rigfx("mantis", 0.6)
	player.add_child(hero)
	ball_visual = _circle(9.0, Color(0.5, 0.95, 1.0), 12)
	ball_visual.visible = false
	player.add_child(ball_visual)
	player.global_position = spawn_point
	add_child(player)
	cam = Camera2D.new()
	cam.zoom = Vector2(1.3, 1.3)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	player.add_child(cam)
	_apply_cam_limits()
	fsm = StateMachine.new()
	fsm.add_state(&"idle", IdleState.new(self, fsm))
	fsm.add_state(&"run", RunState.new(self, fsm))
	fsm.add_state(&"jump", JumpState.new(self, fsm))
	fsm.add_state(&"fall", FallState.new(self, fsm))
	fsm.add_state(&"wallslide", WallSlideState.new(self, fsm))
	fsm.add_state(&"shoot", ShootState.new(self, fsm))
	fsm.add_state(&"hurt", HurtState.new(self, fsm))
	fsm.add_state(&"morph", MorphState.new(self, fsm))
	fsm.add_state(&"talk", TalkState.new(self, fsm))
	fsm.start(&"idle")

# toggles the morph-ball collision footprint + visuals; feet stay planted on
# the ground because the shrunk shape's center is offset down by half the
# height delta instead of shrinking from the middle outward.
func _set_morph(active: bool) -> void:
	if active:
		player_shape.size.y = MORPH_HEIGHT
		player_col.position.y = (NORMAL_HEIGHT - MORPH_HEIGHT) * 0.5
		hero.visible = false
		ball_visual.visible = true
	else:
		player_shape.size.y = NORMAL_HEIGHT
		player_col.position.y = 0.0
		hero.visible = true
		ball_visual.visible = false

# an unmorph is refused if a normal-height body would clip into a ceiling
# right above the ball's current spot.
func _can_unmorph() -> bool:
	var p := player.global_position
	var test := Rect2(p.x - 8.0, p.y - NORMAL_HEIGHT * 0.5 + 2.0, 16.0, NORMAL_HEIGHT - 4.0)
	for r in solid_rects:
		if r.intersects(test):
			return false
	return true

# which state to drop back into once the ball pops back open
func _grounded_or_fall() -> StringName:
	if not on_floor:
		return &"fall"
	return &"run" if absf(input_x) > 0.01 else &"idle"

func _setup_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	banner = Label.new()
	banner.position = Vector2(16, 10)
	banner.text = "rigfx world (loading...)"
	banner.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	banner.add_theme_font_size_override("font_size", 20)
	cl.add_child(banner)
	hud = Label.new()
	hud.position = Vector2(16, 44)
	hud.add_theme_color_override("font_color", Color(1, 1, 1))
	hud.add_theme_font_size_override("font_size", 15)
	cl.add_child(hud)
	# mini-boss health bar, screen-space, top-center; hidden until a boss spawns
	boss_name_label = Label.new()
	boss_name_label.text = "DEMONLORD"
	boss_name_label.position = Vector2(576 - 110, 14)
	boss_name_label.size = Vector2(220, 20)
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.95))
	boss_name_label.add_theme_font_size_override("font_size", 16)
	boss_name_label.visible = false
	cl.add_child(boss_name_label)
	boss_bar_bg = _box(320.0, 16.0, Color(0.1, 0.1, 0.1, 0.85))
	boss_bar_bg.position = Vector2(576, 46)
	boss_bar_bg.visible = false
	cl.add_child(boss_bar_bg)
	boss_bar_fg = _box(314.0, 10.0, Color(0.95, 0.2, 0.55))
	boss_bar_fg.position = Vector2(576, 46)
	boss_bar_fg.visible = false
	cl.add_child(boss_bar_fg)

func _setup_dialogue_ui() -> void:
	dialogue_layer = CanvasLayer.new()
	add_child(dialogue_layer)
	talk_prompt_label = Label.new()
	talk_prompt_label.text = "[E / Up] Talk"
	talk_prompt_label.visible = false
	talk_prompt_label.position = Vector2(500, 580)
	talk_prompt_label.add_theme_color_override("font_color", Color(1, 1, 0.6))
	talk_prompt_label.add_theme_font_size_override("font_size", 16)
	dialogue_layer.add_child(talk_prompt_label)
	dialogue_panel = Panel.new()
	dialogue_panel.visible = false
	dialogue_panel.anchor_left = 0.0
	dialogue_panel.anchor_right = 1.0
	dialogue_panel.anchor_top = 1.0
	dialogue_panel.anchor_bottom = 1.0
	dialogue_panel.offset_left = 60
	dialogue_panel.offset_right = -60
	dialogue_panel.offset_top = -190
	dialogue_panel.offset_bottom = -24
	dialogue_layer.add_child(dialogue_panel)
	dialogue_name_label = Label.new()
	dialogue_name_label.position = Vector2(18, 10)
	dialogue_name_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.9))
	dialogue_name_label.add_theme_font_size_override("font_size", 18)
	dialogue_panel.add_child(dialogue_name_label)
	dialogue_text_label = RichTextLabel.new()
	dialogue_text_label.position = Vector2(18, 38)
	dialogue_text_label.size = Vector2(900, 80)
	dialogue_text_label.bbcode_enabled = false
	dialogue_text_label.scroll_active = false
	dialogue_text_label.add_theme_color_override("default_color", Color(1, 1, 1))
	dialogue_text_label.add_theme_font_size_override("normal_font_size", 17)
	dialogue_panel.add_child(dialogue_text_label)
	dialogue_hint_label = Label.new()
	dialogue_hint_label.position = Vector2(18, 122)
	dialogue_hint_label.text = "[Space/E/Click] continue"
	dialogue_hint_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	dialogue_hint_label.add_theme_font_size_override("font_size", 13)
	dialogue_panel.add_child(dialogue_hint_label)
	for i in 4:
		var b := Button.new()
		b.position = Vector2(18, 118 + i * 30)
		b.size = Vector2(900, 26)
		b.visible = false
		var idx := i
		b.pressed.connect(func(): _choose_dialogue(idx))
		dialogue_panel.add_child(b)
		dialogue_choice_buttons.append(b)

func _spawn_guide_npc() -> void:
	var pos := Vector2(220.0, FLOOR_Y - 20.0)
	var root := Node2D.new()
	root.position = pos
	world_layer.add_child(root)
	var spr := _rigfx("knight", 0.5)
	root.add_child(spr)
	_wlabel(pos, "Guide", Color(0.6, 1.0, 1.0))
	npcs.append({"root": root, "dialogue": "Start"})

func _nearest_npc(pp: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for n in npcs:
		if not is_instance_valid(n["root"]):
			continue
		var d: float = pp.distance_to((n["root"] as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = n
	if best_d <= TALK_RANGE:
		return best
	return {}

func _try_start_dialogue(npc: Dictionary) -> void:
	if dialogue_active or npc.is_empty():
		return
	dialogue_active = true
	dialogue_panel.visible = true
	talk_prompt_label.visible = false
	fsm.transition_to(&"talk", {})
	yarn.start(String(npc.get("dialogue", "Start")))

func _on_yarn_line(speaker: String, full_text: String) -> void:
	dialogue_full_text = full_text
	dialogue_revealed = 0.0
	dialogue_name_label.text = speaker
	dialogue_text_label.text = ""
	dialogue_hint_label.text = "[Space/E/Click] continue"
	for b in dialogue_choice_buttons:
		b.visible = false
	dialogue_choices_pending = []

func _on_yarn_choices(options: Array) -> void:
	dialogue_full_text = ""
	dialogue_revealed = 0.0
	dialogue_name_label.text = ""
	dialogue_text_label.text = "Choose:"
	dialogue_choices_pending = options
	dialogue_hint_label.text = "[1-%d or click] choose" % options.size()
	for i in dialogue_choice_buttons.size():
		var b := dialogue_choice_buttons[i]
		if i < options.size():
			b.text = "%d. %s" % [i + 1, options[i]]
			b.visible = true
		else:
			b.visible = false

func _choose_dialogue(i: int) -> void:
	if dialogue_choices_pending.is_empty():
		return
	dialogue_choices_pending = []
	yarn.choose(i)

func _on_yarn_end() -> void:
	dialogue_active = false
	dialogue_panel.visible = false
	dialogue_choices_pending = []
	if fsm.current_name == &"talk":
		fsm.transition_to((&"run" if absf(input_x) > 0.01 else &"idle"), {})

func _process_dialogue(delta: float) -> void:
	if not dialogue_active:
		return
	if dialogue_choices_pending.is_empty() and dialogue_full_text.length() > 0:
		dialogue_revealed = min(dialogue_revealed + delta * 42.0, float(dialogue_full_text.length()))
		dialogue_text_label.text = dialogue_full_text.substr(0, int(dialogue_revealed))
	var continue_held := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var continue_pressed := continue_held and not dialogue_continue_prev
	dialogue_continue_prev = continue_held
	if dialogue_choices_pending.is_empty():
		if continue_pressed:
			if int(dialogue_revealed) < dialogue_full_text.length():
				dialogue_revealed = float(dialogue_full_text.length())
				dialogue_text_label.text = dialogue_full_text
			else:
				yarn.continue_line()
	else:
		for i in range(1, min(dialogue_choices_pending.size(), 9) + 1):
			var key := KEY_0 + i
			if Input.is_key_pressed(key):
				_choose_dialogue(i - 1)
				break

func _physics_process(delta: float) -> void:
	var raw_x := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): raw_x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): raw_x += 1.0
	var jump_held := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	var jump_pressed := jump_held and not jump_held_prev
	var jump_released := (not jump_held) and jump_held_prev
	jump_held_prev = jump_held

	var fire_held := Input.is_key_pressed(KEY_Z) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var fire_pressed := fire_held and not beam_pressed_prev
	beam_pressed_prev = fire_held

	var talk_held := Input.is_key_pressed(KEY_E) or Input.is_action_pressed(&"ui_up")
	var talk_pressed := talk_held and not talk_key_prev
	talk_key_prev = talk_held

	var talk_active := fsm.current_name == &"talk"
	var move_locked := not fsm.current.allows_movement()

	input_x = (0.0 if move_locked else raw_x)
	jump_pressed_edge = jump_pressed and not move_locked
	fire_pressed_edge = fire_pressed and not move_locked
	talk_pressed_edge = talk_pressed

	did_jump_this_frame = false
	did_wall_kick_this_frame = false
	touching_wall_dir = 0.0
	if talk_active:
		player.velocity = Vector2.ZERO
		on_floor = player.is_on_floor()
		player.move_and_slide()
	else:
		on_floor = player.is_on_floor()
		if on_floor:
			coyote_timer = COYOTE_TIME
		else:
			coyote_timer = max(0.0, coyote_timer - delta)
		if jump_pressed_edge:
			jump_buffer_timer = JUMP_BUFFER_TIME
		else:
			jump_buffer_timer = max(0.0, jump_buffer_timer - delta)

		var is_morphed := fsm.current_name == &"morph"
		# wall-jump: only owned-and-airborne checks the last move_and_slide's wall
		# contact, same 1-frame-lagged pattern on_floor already uses above.
		if has_wall_jump and not on_floor and not is_morphed and player.is_on_wall():
			var wn: Vector2 = player.get_wall_normal()
			if absf(wn.x) > 0.5:
				touching_wall_dir = signf(-wn.x)

		var vel := player.velocity
		vel.y += GRAVITY * delta
		if vel.y > MAX_FALL_SPEED:
			vel.y = MAX_FALL_SPEED
		if fsm.current_name == &"wallslide" and touching_wall_dir != 0.0 and vel.y > WALL_SLIDE_MAX_FALL:
			vel.y = WALL_SLIDE_MAX_FALL
		# coyote-time + jump-buffer resolve into one authoritative jump trigger
		# here; every grounded/airborne hero state reacts to did_jump_this_frame
		# instead of re-deriving its own (laggier) jump condition. A wall kick
		# takes priority over a normal jump while wall-sliding against a wall.
		if fsm.current_name == &"wallslide" and touching_wall_dir != 0.0 and jump_buffer_timer > 0.0:
			vel.x = -touching_wall_dir * WALL_JUMP_VX
			vel.y = WALL_JUMP_VY
			jump_buffer_timer = 0.0
			coyote_timer = 0.0
			did_wall_kick_this_frame = true
			facing_x = -touching_wall_dir
		elif jump_buffer_timer > 0.0 and coyote_timer > 0.0 and not is_morphed:
			vel.y = JUMP_VELOCITY
			jump_buffer_timer = 0.0
			coyote_timer = 0.0
			did_jump_this_frame = true
		if jump_released and vel.y < 0.0:
			vel.y *= JUMP_CUT_MULT

		if not move_locked and not did_wall_kick_this_frame:
			var target_speed := input_x * (MORPH_SPEED if is_morphed else MOVE_SPEED)
			if on_floor:
				vel.x = target_speed
			else:
				vel.x = lerp(vel.x, target_speed, AIR_CONTROL)
		pre_slide_vel_y = vel.y
		player.velocity = vel
		player.move_and_slide()

	# fell into the void beneath the room -> respawn
	if player.global_position.y > FLOOR_Y + 1200.0:
		_respawn_player()

	on_floor = player.is_on_floor()
	fsm.physics_update(delta)

	# --- NPC proximity + talk trigger (locks hero into the 'talk' state) ---
	var pp0 := player.global_position
	near_npc = _nearest_npc(pp0)
	talk_prompt_label.visible = (not near_npc.is_empty()) and not dialogue_active
	if talk_pressed_edge and not dialogue_active and not near_npc.is_empty():
		_try_start_dialogue(near_npc)
	_process_dialogue(delta)

	var pp := player.global_position
	for i in range(coins.size() - 1, -1, -1):
		var c = coins[i]
		if not is_instance_valid(c):
			coins.remove_at(i); continue
		c.rotation += delta * 2.0
		if pp.distance_to(c.global_position) < 26.0:
			c.queue_free(); coins.remove_at(i); score += 1

	# --- morph-ball toggle: press Down/S to ball up (grounded, idle/run only)
	# and again to unmorph, if the ceiling overhead allows it ---
	var morph_held := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var morph_pressed := morph_held and not morph_key_prev
	morph_key_prev = morph_held
	if morph_pressed and not dialogue_active:
		if fsm.current_name == &"morph":
			if _can_unmorph():
				fsm.transition_to(_grounded_or_fall(), {})
		elif has_morph_ball and on_floor and (fsm.current_name == &"idle" or fsm.current_name == &"run"):
			fsm.transition_to(&"morph", {})

	# --- ability pickups: morph ball, missile launcher + energy tanks ---
	for i in range(morph_pickups.size() - 1, -1, -1):
		var mo := morph_pickups[i]
		if not is_instance_valid(mo):
			morph_pickups.remove_at(i); continue
		if pp.distance_to(mo.global_position) < 28.0:
			mo.queue_free(); morph_pickups.remove_at(i)
			has_morph_ball = true
			if banner:
				banner.text = "Morph Ball acquired! Press Down/S to roll through tight crawl gaps."
	for i in range(missile_pickups.size() - 1, -1, -1):
		var mp := missile_pickups[i]
		if not is_instance_valid(mp):
			missile_pickups.remove_at(i); continue
		if pp.distance_to(mp.global_position) < 28.0:
			mp.queue_free(); missile_pickups.remove_at(i)
			has_missiles = true
			missile_count = MISSILE_MAX
			if banner:
				banner.text = "Missile Launcher acquired! Hold Shift to fire - it can blast the sealed door."
	for i in range(wall_jump_pickups.size() - 1, -1, -1):
		var wp := wall_jump_pickups[i]
		if not is_instance_valid(wp):
			wall_jump_pickups.remove_at(i); continue
		if pp.distance_to(wp.global_position) < 28.0:
			wp.queue_free(); wall_jump_pickups.remove_at(i)
			has_wall_jump = true
			if banner:
				banner.text = "Wall Jump acquired! Hold toward a wall while falling, then jump again to kick off it."
	for i in range(energy_tanks.size() - 1, -1, -1):
		var et := energy_tanks[i]
		if not is_instance_valid(et):
			energy_tanks.remove_at(i); continue
		if pp.distance_to(et.global_position) < 28.0:
			et.queue_free(); energy_tanks.remove_at(i)
			player_max_hp += ENERGY_TANK_BONUS
			player_hp = player_max_hp
			if banner:
				banner.text = "Energy Tank collected! Max energy increased."

	# --- combat input (melee stays independent of the beam FSM state) ---
	attack_cd = max(0.0, attack_cd - delta)
	attack_fx_timer = max(0.0, attack_fx_timer - delta)
	invuln_timer = max(0.0, invuln_timer - delta)
	beam_cd = max(0.0, beam_cd - delta)
	missile_cd = max(0.0, missile_cd - delta)
	# actions (melee/missile/aim) are gated on allows_action(), separately from
	# allows_movement() - lets the morph-ball roll (movement ok) while still
	# blocking combat, same way vanilla Metroid can't shoot while balled up.
	if fsm.current.allows_action():
		var attack_pressed := Input.is_key_pressed(KEY_X) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if attack_pressed and not attack_pressed_prev and attack_cd <= 0.0:
			_try_attack()
		attack_pressed_prev = attack_pressed
		# --- missile input: independent of the beam FSM state, same as melee;
		# limited ammo, the ability that unlocks the sealed door (see _fire_missile)
		var missile_held := Input.is_key_pressed(KEY_SHIFT)
		var missile_pressed := missile_held and not missile_pressed_prev
		missile_pressed_prev = missile_held
		if missile_pressed and has_missiles and missile_count > 0 and missile_cd <= 0.0:
			_fire_missile()
		# --- beam aim direction (hold C to aim up / diagonal, like Samus); actual
		# firing + cooldown is owned by the hero FSM's 'shoot' state now. ---
		var aim_up := Input.is_key_pressed(KEY_C)
		if aim_up:
			var h := input_x if absf(input_x) > 0.01 else 0.0
			aim_dir = Vector2(h, -1.0).normalized()
		else:
			aim_dir = Vector2(facing_x, 0.0)
	else:
		attack_pressed_prev = false
		missile_pressed_prev = false
		if fsm.current_name == &"morph":
			aim_dir = Vector2(facing_x, 0.0)
	var facing := Vector2(facing_x, 0.0)
	if is_instance_valid(slash_node):
		slash_node.visible = attack_fx_timer > 0.0
		if slash_node.visible:
			slash_node.position = facing * 34.0
			slash_node.rotation = facing.angle()
	elif attack_fx_timer > 0.0:
		slash_node = _diamond(26.0, Color(1.0, 1.0, 0.8, 0.85))
		# parented to the player body (not hero), so the hero's squash/turn scale
		# tweens never double-flip or double-scale the slash effect.
		player.add_child(slash_node)
	_update_beams(delta)
	_update_missiles(delta)
	_update_boss_projectiles(delta)

	# --- enemy AI + dynamic spawning ---
	_update_enemies(delta)
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = SPAWN_INTERVAL
		_spawn_wild_enemy()

	var missile_hud := ("%d/%d" % [missile_count, MISSILE_MAX]) if has_missiles else "LOCKED"
	var door_hud := "OPEN" if door_open else "SEALED"
	var morph_hud := ("BALL" if fsm.current_name == &"morph" else "ready") if has_morph_ball else "LOCKED"
	var wall_hud := ("SLIDE" if fsm.current_name == &"wallslide" else "ready") if has_wall_jump else "LOCKED"
	var boss_hud := "DEFEATED" if boss_defeated else ("FIGHT!" if not active_boss.is_empty() else ("ahead" if door_open else "-"))
	hud.text = "Side-scroll platformer - A/D move - Space/Up jump (hold) - X/Click melee - Z/RightClick beam (hold C aim up) - Shift missile - S/Down morph ball\npos %d, %d   on_floor %s   coins %d\nHP %d/%d   missiles %s   morph %s   wall-jump %s   door %s   mini-boss %s   kills %d   enemies %d" % [int(pp.x), int(pp.y), str(on_floor), score, int(player_hp), int(player_max_hp), missile_hud, morph_hud, wall_hud, door_hud, boss_hud, kills, enemies.size()]
