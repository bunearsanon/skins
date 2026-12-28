-- Caine's face. His head is two floating jaws with the eyes between them, so everything he shows is a move of the jaws.
-- A move that takes one frame looks like a fault on something that big: here every weight glides, starts softly and ends softly,
-- and the jaws stand still while nobody speaks.
-- Goes into the pack as `script.luau` (plugin v2.0.37 or newer; older ones ignore it).

-- HOW FAST THINGS GLIDE. 95 % of the way takes 4.7 / speed seconds. Smaller is softer.
local SPEECH, MOOD, WHEEL = 18, 9, 12

-- WHEN HE SPEAKS. `ctx.open` (0 shut, 1 wide) is no proof of it: the actors breathe and stand about with parted lips, and the game calls that
-- "talking", too. A resting mouth in free roam was at 0.2; out of breath it may reach 0.55 (a guess). In the four cutscene clips measured,
-- nearly every spoken line goes above 0.62 at least once.
-- So he starts to speak when the mouth opens further than LOUD, or when it moves a lot (START). He goes on until it has neither been open
-- further than KEEP lately, nor moved (STOP). MEMORY, LATELY: how long movement and opening count (seconds).
-- If the jaws still move in silence, raise LOUD and KEEP. If he misses quiet lines, lower them.
local LOUD, KEEP, LATELY = 0.62, 0.52, 1.0
local START, STOP, MEMORY = 0.50, 0.14, 0.45
-- Smaller movements than this are noise.
local NOISE = 0.06
-- How fast the jaws go over into speech, and back to the open grin.
local GATE_ON, GATE_OFF = 22, 9

-- WHAT THE JAWS DO WITH IT. At rest they are open. In speech they are shut this far at opening 0, at rest at REST, and widest at WIDE.
local SHUT, REST, WIDE = 0.45, 0.28, 0.80
local CLOSED = "ff"
-- A shape stays at least this long (seconds), or they would tremble between two.
local HOLD = 0.15
-- The pack has these mouth shapes smaller than they are meant, by this factor (`SPEECH_SIZE` in `prepare_caine.py`): bigger ones the plugin
-- would only show all in or all out. A weight can be 1.6 at most.
local SIZE: { [string]: number } = { aa = 0.80, oh = 0.62, ou = 0.74, ff = 0.70, ss = 0.62, ch = 0.78 }
local VOWEL = { aa = true, oh = true, e = true, ih = true, ou = true }

-- MOODS. The game's actors frown a little much of the time. A mood shows from ON (0 to 1) and goes below OFF, and the game has to mean it for
-- WAIT_UP or WAIT_DOWN seconds. From STRONG on, a smile is the whole show, and anger is fury.
local ON, OFF, STRONG, LESS = 0.45, 0.25, 0.75, 0.25
local WAIT_UP, WAIT_DOWN = 0.20, 0.80
-- talk: what is left of the pose while he speaks, so that the jaws have room.
local POSES: { [string]: { shape: string, talk: number } } = {
	smile = { shape = "Smile", talk = 0.85 },
	show = { shape = "Showtime", talk = 0.60 },
	sad = { shape = "Sad", talk = 0.85 },
	angry = { shape = "Angry", talk = 0.85 },
	furious = { shape = "Furious", talk = 0.85 },
	surprised = { shape = "Surprised", talk = 0.70 },
}
local STRONGER = { smile = "show", angry = "furious" }

-- He does not blink by himself: he has no eyelids, only the jaws, and shutting them every few seconds looks like a word.
-- "Blink" on the wheel still shuts them.

type Glide = { at: number, speed: number }
local glides: { [string]: Glide } = {}
local before, travelled, widest = nil :: number?, 0, 0
local speaking, gate = false, { at = 0, speed = 0 }
local shape, shape_age = "aa", 1
local mood: string?, asked: string?, asked_for = nil, nil, 0
local held_before: { [string]: boolean } = {}
local chosen: string? = nil

-- A spring that never swings over: no jump in the position, and none in the speed.
local function glide(g: Glide, goal: number, speed: number, dt: number): number
	local off = g.at - goal
	local push = (g.speed + speed * off) * dt
	local left = math.exp(-speed * dt)
	g.at, g.speed = goal + (off + push) * left, (g.speed - speed * push) * left
	if math.abs(g.at - goal) < 0.0005 and math.abs(g.speed) < 0.005 then
		g.at, g.speed = goal, 0 -- there: stand still
	end
	return g.at
end

local function hears_speech(open: number, dt: number): boolean
	-- `before` follows the opening like a dragged weight: small trembling does not move it.
	local last = before or open
	local step = 0
	if open > last + NOISE then
		step = open - NOISE - last
	elseif open < last - NOISE then
		step = open + NOISE - last
	end
	before = last + step
	travelled = travelled * math.exp(-dt / MEMORY) + math.abs(step)
	widest = math.max(open, widest * math.exp(-dt / LATELY))
	if speaking then
		return widest > KEEP or travelled > STOP
	end
	return open > LOUD or travelled > START
end

local function wanted_mood(ctx): string?
	local name: string? = ctx.mood
	if not name or ctx.idle then
		return nil
	end
	local much = ctx.moods[name]
	local more = STRONGER[name]
	if much < (if mood == name or (more and mood == more) then OFF else ON) then
		return nil
	end
	return if more and much > (if mood == more then STRONG - LESS else STRONG) then more else name
end

function on_face(ctx)
	local w, ease, dt = ctx.weights, ctx.ease, ctx.dt
	local goal: { [string]: number } = {}

	-- The wheel: only the face picked last. Two of them would add up and push the jaws through each other.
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

	speaking = hears_speech(ctx.open, dt)
	local voice = glide(gate, if speaking then 1 else 0, if speaking then GATE_ON else GATE_OFF, dt)

	-- Moods
	local want = wanted_mood(ctx)
	asked_for = if want == asked then asked_for + dt else 0
	asked = want
	if want ~= mood and asked_for >= (if want then WAIT_UP else WAIT_DOWN) then
		mood = want
	end
	if chosen then
		goal[chosen] = ctx.held[chosen]
	elseif mood then
		local p = POSES[mood]
		goal[p.shape] = 1 - voice * (1 - p.talk)
	end

	-- Speech
	shape_age += dt
	if ctx.viseme and ctx.viseme ~= shape and shape_age >= HOLD then
		shape, shape_age = ctx.viseme, 0
	end
	if voice > 0 then
		-- On top of a face from the wheel, speech only opens the jaws: some of those have them shut already, and the teeth would cross.
		local shut = if chosen then 0 else SHUT * math.clamp(1 - ctx.open / REST, 0, 1)
		local wide = math.clamp((ctx.open - REST) / (WIDE - REST), 0, 1)
		local by = if VOWEL[shape] then CLOSED else shape
		goal["vrc.v_" .. by] = (goal["vrc.v_" .. by] or 0) + voice * shut / (SIZE[by] or 1)
		if VOWEL[shape] then
			goal["vrc.v_" .. shape] = (goal["vrc.v_" .. shape] or 0) + voice * wide / (SIZE[shape] or 1)
		end
	end

	for name in w do
		local g = glides[name]
		if not g then
			g = { at = 0, speed = 0 }
			glides[name] = g
		end
		local speed = if string.sub(name, 1, 6) == "vrc.v_" then SPEECH elseif chosen then WHEEL else MOOD
		w[name] = glide(g, goal[name] or 0, speed, dt)
		ease[name] = math.huge -- the glide is all the easing there is
	end
	ctx.blink = 0
end
