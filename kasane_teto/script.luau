-- Kasane Teto's face (Fortnite Character_CactusBait): a calm shut mouth at rest, lips that flap with the syllables, short
-- moods. Goes into the pack as `script.luau` (plugin v2.0.37 or newer). Made from `TEMPLATE_FACE_SCRIPT.luau`.
-- Happy, Laugh, Smirk, Wink and Sleepy come from the wheel only.

-- ================================================================== THIS AVATAR

-- The face at rest: shut mouth, nothing lopsided.
local REST: { [string]: number } = { Smile = 0.12 }
-- Every shape the script owns besides speech and the lids. All that are not asked for are put to 0.
local FACES = { "Smile", "Smirk", "Happy", "Laugh", "Angry", "Sad", "Surprised", "Wink", "Sleepy" }
local VISEMES = { "aa", "oh", "e", "ih", "ou", "dd", "ff", "ss", "ch" }
-- Sounds the plugin never asks for. Kept at 0.
local UNUSED = { "kk", "nn", "pp", "rr", "th" }
-- Wheel faces with an open mouth: they make room while a sound is on top of them.
local OPEN_FACES: { [string]: boolean } = { Happy = true, Laugh = true, Surprised = true }
-- Faces that lower the lids themselves: they make room for a blink, or the two would add up.
local LID_FACES: { [string]: boolean } = { Sad = true }

-- Which shape a mood shows and how strong. What is not here never shows by itself (wheel only).
-- on, off: strength of the acting (0 to 1) to start and to stay. wait: seconds before it shows.
-- most: after this many seconds of it the face has had enough. rest: seconds of getting over it, per second of calm.
type Gate = { shape: string, weight: number, talk: number, on: number, off: number, wait: number, most: number, rest: number }
local GATES: { [string]: Gate } = {
	smile = { shape = "Smile", weight = 0.80, talk = 0.45, on = 0.40, off = 0.25, wait = 0.1, most = math.huge, rest = 1 },
	sad = { shape = "Sad", weight = 0.55, talk = 0.35, on = 0.65, off = 0.45, wait = 0.4, most = 3.0, rest = 0.25 },
	angry = { shape = "Angry", weight = 0.55, talk = 0.40, on = 0.75, off = 0.50, wait = 0.6, most = 2.0, rest = 0.2 },
	-- A gasp has an open mouth. Keep it small, short and rare.
	surprised = { shape = "Surprised", weight = 0.35, talk = 0.20, on = 0.75, off = 0.50, wait = 0.15, most = 0.8, rest = 0.1 },
}
local MOODS = { "smile", "sad", "angry", "surprised" }

-- ================================================================== TIMING (proven; change only with the gates run again)

-- Speech starts with a CLEAR syllable: the acted mouth opens past LOUD and rises RISE above its last low, faster than
-- SLOPE per second. Breathing (under 0.6 per second), panting and most of the game's idle faces (under 0.45) never do.
-- It opens a window of ARMED seconds in which every syllable counts, quiet ones too, down to SOFT_SLOPE.
local LOUD, RISE, SLOPE = 0.55, 0.04, 1.6
local SOFT_RISE, SOFT_SLOPE, ARMED = 0.006, 0.08, 3.0
-- It ends when the mouth has come down FALL from its last high, which sinks at SINK per second.
local FALL, SINK = 0.05, 0.4
-- Below SMALL the lips are shut. From FULL on a sound gets a full shape, below it HALF of one.
local SMALL, FULL, HALF = 0.10, 0.50, 0.80
-- A shape stays at least HOLD and at most LONGEST seconds; after it the lips are shut for at least GAP.
local HOLD, LONGEST, GAP = 0.16, 0.45, 0.05
-- Strength of the sounds (1 = the shape as built). SNAP: how fast it opens, SHUT: how fast it closes (per second).
local SPEECH, SNAP, SHUT = 0.68, 42, 55
-- A pause shorter than this is still the same sentence.
local PAUSE = 0.35
-- Moods: held at least this long, how fast they come and go.
local MOOD_HOLD, MOOD_SNAP, MOOD_LEAVE = 0.50, 18, 9
-- Blinks while nothing is acted: seconds between two, the random part, and seconds to shut or open.
local BLINK_MIN, BLINK_MORE, LID = 2.4, 3.2, 0.07
-- Glances, for packs with `Look_Left` and `Look_Right`: seconds between two, the random part, how far (1 = the rim).
local DART_MIN, DART_MORE, DART = 2.0, 3.0, 0.5

-- ================================================================== STATE

type Feeling = { asked: number, tired: number, enough: boolean }
local feelings: { [string]: Feeling } = {}
for name, g in GATES do
	-- A limited mood starts tired, or it would show whenever the avatar is put on in a tense moment.
	local limited = g.most < math.huge
	feelings[name] = { asked = 0, tired = if limited then 0.65 * g.most else 0, enough = limited }
end
local mouth = { shape = "aa", level = 0, age = 1 }
local low, high = 0, 0
local sharp, since_sharp = 0, math.huge -- the low for clear syllables, and seconds since the last one
local quiet = 1
local mood: string?, mood_age = nil, 1
local held_before: { [string]: boolean } = {}
local chosen: string? = nil
local blink_at, blinks, lid, shutting = 2, 0, 0, false
local dart_at, darts, dart = 1, 0, 0

-- The same numbers every time, 0..1, that look like chance.
local function chance(n: number): number
	local x = math.sin(n * 12.9898) * 43758.5453
	return x - math.floor(x)
end

-- The strongest mood that may show now
local function feel(moods: { [string]: number }, dt: number): string?
	local best: string?, best_score = nil, 0
	for _, name in MOODS do
		local g = GATES[name]
		if not g then
			continue
		end
		local f, v, now = feelings[name], moods[name] or 0, name == mood
		f.asked = if v >= g.on then f.asked + dt else 0
		if g.most < math.huge then
			f.tired = math.clamp(f.tired + (if v >= (if now then g.off else g.on) then dt else -dt * g.rest), 0, g.most)
			f.enough = f.tired >= g.most or (f.enough and f.tired > g.most * 0.4)
		end
		local shows = if now then v >= g.off else f.asked > g.wait
		local score = v + (if now then 0.12 else 0)
		if shows and not f.enough and score > best_score then
			best, best_score = name, score
		end
	end
	return best
end

function on_face(ctx)
	local w, ease, dt = ctx.weights, ctx.ease, ctx.dt
	local function set(name: string, target: number, speed: number)
		if w[name] then
			w[name], ease[name] = target, speed
		end
	end

	-- 1. Is there a sound right now? `mouth.level` is 0 for shut lips. `ctx.talking` is true for breathing, so it is not used.
	mouth.age += dt
	sharp = math.min(ctx.open, sharp + SLOPE * dt)
	local clear = ctx.open > LOUD and ctx.open - sharp > RISE
	since_sharp = if clear then 0 else since_sharp + dt
	local armed = since_sharp < ARMED
	low = math.min(ctx.open, low + SOFT_SLOPE * dt)
	high = math.max(ctx.open, high - SINK * dt)
	if mouth.level == 0 then
		if armed and ctx.open > SMALL and ctx.open - low > SOFT_RISE and mouth.age >= GAP then
			mouth.shape, mouth.level, mouth.age = ctx.viseme or mouth.shape, if ctx.open < FULL then HALF else 1, 0
			low, high = ctx.open, ctx.open
		end
	elseif mouth.age >= HOLD and (ctx.open < SMALL or high - ctx.open > FALL or mouth.age > LONGEST) then
		mouth.level, mouth.age = 0, 0
		low = ctx.open
	end
	quiet = if mouth.level > 0 then 0 else quiet + dt
	local talking = quiet < PAUSE

	-- 2. The wheel: only the face picked last, two would add up
	local now_held: { [string]: boolean } = {}
	for name in ctx.held do
		now_held[name] = true
		if not held_before[name] or chosen == nil then
			chosen = name
		end
	end
	if chosen and not now_held[chosen] then
		chosen = next(now_held)
	end
	held_before = now_held

	-- 3. Moods. `ctx.moods` is the acting itself: the weights are already turned down for speech and half-shut eyes.
	mood_age += dt
	local acted = feel(ctx.moods, dt)
	if chosen or ctx.idle or not ctx.acting then
		mood, mood_age = nil, MOOD_HOLD
	elseif acted ~= mood and mood_age >= MOOD_HOLD then
		mood, mood_age = acted, 0
	end

	-- 4. Lids. Acted blinks are the game's; while nothing is acted they come at uneven times.
	if not ctx.acting then
		if ctx.time >= blink_at then
			blinks += 1
			blink_at, shutting = ctx.time + BLINK_MIN + BLINK_MORE * chance(blinks), true
		end
		lid = math.clamp(lid + (if shutting then dt else -dt) / LID, 0, 1)
		if lid >= 1 then
			shutting = false
		end
		if not chosen then
			ctx.blink = lid * lid * (3 - 2 * lid)
		end
	end
	local open_eyes = 1 - math.clamp(ctx.blink, 0, 1)

	-- 5. The face: rest, or one gated mood on top of it, or the wheel's pick
	local gate = if mood then GATES[mood] else nil
	for _, name in FACES do
		local target, speed = REST[name] or 0, MOOD_LEAVE
		if gate and gate.shape == name then
			target, speed = if talking then gate.talk else gate.weight, MOOD_SNAP
		end
		if LID_FACES[name] then
			target *= open_eyes
			if open_eyes < 1 then
				speed = math.huge
			end
		end
		if chosen then
			target, speed = 0, MOOD_SNAP
			if name == chosen then
				target = ctx.held[name] * (if talking and OPEN_FACES[name] then 0.6 else 1)
			end
		end
		set(name, target, speed)
	end

	-- 6. The sound's shape
	for _, v in VISEMES do
		local name = "vrc.v_" .. v
		if not ctx.held[name] then
			local much = if v == mouth.shape then mouth.level * SPEECH else 0
			if chosen and OPEN_FACES[chosen] then
				much *= 0.6
			end
			set(name, much, if mouth.level > 0 then SNAP else SHUT)
		end
	end
	for _, v in UNUSED do
		local name = "vrc.v_" .. v
		if not ctx.held[name] then
			set(name, 0, SHUT)
		end
	end

	-- 7. Glances
	if w.Look_Left and not chosen then
		if ctx.time >= dart_at then
			darts += 1
			dart_at = ctx.time + DART_MIN + DART_MORE * chance(darts + 0.5)
			dart = if dart ~= 0 or chance(darts + 0.25) < 0.4 then 0 elseif chance(darts + 0.75) < 0.5 then -DART else DART
		end
		set("Look_Left", math.max(-dart, 0), 40)
		set("Look_Right", math.max(dart, 0), 40)
	end
end
