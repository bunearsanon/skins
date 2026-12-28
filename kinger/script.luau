-- Kinger's face, pose to pose like in the show. He has no mouth, so his eyes do all of it: they pop into a pose, go a little too far,
-- and then hold still. While he talks they hop from shape to shape.
-- Goes into the pack as `script.luau` (plugin v2.0.37 or newer; older ones ignore it). Put him on again after a change.
-- The timing is Jax's (`jax.luau`), measured on six clips of the show.

-- Speech: how long a shape stays at least (seconds), and how fast the next one comes (95 % of the way after 3 / SNAP seconds).
local HOLD, SNAP, RETURN = 0.10, 45, 14
-- How far the acted mouth has to open for a small and for a full hop.
local SMALL, FULL, HALF = 0.10, 0.40, 0.55
-- A hop goes too far for this long.
local OVER, OVER_FOR = 1.15, 0.05
-- How long a pause in his speech may be before the eyes come to rest.
local PAUSE = 0.35
-- Moods: held at least this long, how fast they come and go.
local MOOD_HOLD, MOOD_SNAP, MOOD_LEAVE = 0.50, 24, 10
-- A smile stronger than this pushes his lower lids up.
local BEAM = 0.55
-- WHEN A MOOD SHOWS. The game's own faces frown a lot: Jason's gameplay moods ("concentration", "nervous", "injured") hold a frown at
-- full strength for as long as they last, while an angry moment in a cutscene is over after 1 to 4 seconds. So strength alone does not
-- tell them apart: a frown that does not let up wears off, and his eyes go wide again.
-- on, off: how strong the mood has to be to start and to stay (0 to 1). wait: how long before it shows, in seconds.
-- most: after so many seconds of it he has had enough. rest: seconds of getting over it, for each second of calm.
type Gate = { on: number, off: number, wait: number, most: number, rest: number }
local GATES: { [string]: Gate } = {
	angry = { on = 0.70, off = 0.45, wait = 0.15, most = 3, rest = 0.25 },
	sad = { on = 0.60, off = 0.40, wait = 0.15, most = 8, rest = 0.5 },
	smile = { on = 0.35, off = 0.20, wait = 0, most = math.huge, rest = 1 },
	surprised = { on = 0.35, off = 0.20, wait = 0, most = math.huge, rest = 1 },
}
local MOODS = { "smile", "sad", "angry", "surprised" }
-- Once he has had enough, it takes this share of `most` to be ready again.
local READY = 0.4
-- His face at rest: this much of "Surprised", for eyes that are a little too wide.
local STARTLED = 0.25
-- The lids need this long to shut (seconds).
local LID = 0.045
-- At rest the eyes float: height (share of the "aa" hop, 2 cm), stagger (share of "dd", 0.8 cm) and speed.
local FLOAT, STAGGER, FLOAT_SPEED = 0.16, 0.25, 1.5

-- pop: how far a new pose goes too far, for how long. shut: what is left of it behind closed lids; the lids are as big as the
-- eyes at rest and would not cover bigger ones. brow: the pose without its lids, which stays while he blinks.
-- come: how fast it comes, if not with MOOD_SNAP.
type Pose = { shape: string, pop: number, pop_for: number, shut: number, brow: string?, come: number? }
local POSES: { [string]: Pose } = {
	smile = { shape = "Smile", pop = 1.3, pop_for = 0.09, shut = 1 },
	beam = { shape = "Happy", pop = 1, pop_for = 0, shut = 0 },
	sad = { shape = "Sad", pop = 1, pop_for = 0, shut = 0, brow = "Brow_Sad" },
	angry = { shape = "Angry", pop = 1, pop_for = 0, shut = 0, brow = "Brow_Angry", come = 12 },
	surprised = { shape = "Surprised", pop = 1.35, pop_for = 0.10, shut = 0.30 },
}
local VISEMES = { "aa", "oh", "e", "ih", "ou", "dd", "ff", "ss", "ch" }

local talk = { shape = "aa", level = 0, age = 1 }
local mood: string?, mood_age = nil, 1
-- asked: how long the game has asked for a mood. tired: seconds he has had of it. He starts a little tired, or he would frown whenever
-- he is put on in the middle of a tense moment.
type Feeling = { asked: number, tired: number, enough: boolean }
local feelings: { [string]: Feeling } = {}
for name, g in GATES do
	local limited = g.most < math.huge
	feelings[name] = { asked = 0, tired = if limited then 0.65 * g.most else 0, enough = limited }
end
local quiet, lid = 1, 0
local held_before: { [string]: boolean } = {}
local chosen: string? = nil

local function level(open: number): number
	return if open < SMALL then 0 elseif open < FULL then HALF else 1
end

-- The strongest mood that may show now
local function feel(moods: { [string]: number }, dt: number): string?
	local best: string?, best_score = nil, 0
	for _, name in MOODS do
		local g, f, v = GATES[name], feelings[name], moods[name] or 0
		local now = name == mood or (name == "smile" and mood == "beam")
		f.asked = if v >= g.on then f.asked + dt else 0
		if g.most < math.huge then
			f.tired = math.clamp(f.tired + (if v >= (if now then g.off else g.on) then dt else -dt * g.rest), 0, g.most)
			f.enough = f.tired >= g.most or (f.enough and f.tired > g.most * READY)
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

	-- The wheel: only the face picked last. Two of them would add up, and the lids of both come through each other.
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
	for name in now_held do
		if name ~= chosen then
			w[name] = 0
		end
		ease[name] = MOOD_SNAP
	end

	-- Moods. `ctx.moods` is the acting itself: the weights are already turned down for half-shut eyes.
	mood_age += dt
	local acted: string? = feel(ctx.moods, dt)
	if acted == "smile" and (ctx.moods.smile > BEAM or (mood == "beam" and ctx.moods.smile > BEAM - 0.2)) then
		acted = "beam"
	end
	if chosen or ctx.idle then
		mood, mood_age = nil, MOOD_HOLD
	elseif acted ~= mood and mood_age >= MOOD_HOLD then
		mood, mood_age = acted, 0
	end

	-- Lids: open or shut, with two or three frames on the way
	lid = math.clamp(lid + (if ctx.blink > 0.5 then dt else -dt) / LID, 0, 1)
	if not chosen then
		for name, p in POSES do
			if w[p.shape] then
				local full = if name ~= mood then 0 elseif mood_age < p.pop_for then p.pop else 1
				w[p.shape] = full * (1 - lid * (1 - p.shut))
				ease[p.shape] = if name ~= mood then MOOD_LEAVE elseif lid > 0 then math.huge else p.come or MOOD_SNAP
				if p.brow and w[p.brow] then
					w[p.brow] = full * lid
					ease[p.brow] = math.huge
				end
			end
		end
	end

	-- At rest
	if not chosen and not mood and w.Surprised then
		w.Surprised = STARTLED * (1 - lid * (1 - POSES.surprised.shut))
	end

	-- Speech
	quiet = if ctx.open >= SMALL then 0 else quiet + dt
	talk.age += dt
	local now = level(ctx.open)
	if talk.age >= HOLD and (now ~= talk.level or (now > 0 and ctx.viseme ~= talk.shape)) then
		talk.shape, talk.level, talk.age = ctx.viseme or talk.shape, now, 0
	end
	for _, v in VISEMES do
		local name = "vrc.v_" .. v
		if w[name] and not now_held[name] then
			w[name] = if v ~= talk.shape then 0 elseif talk.age < OVER_FOR then talk.level * OVER else talk.level
			ease[name] = if talk.level > 0 then SNAP else RETURN
		end
	end
	if quiet > PAUSE and not chosen then
		local t = ctx.time * FLOAT_SPEED
		w["vrc.v_aa"] = FLOAT * (0.5 + 0.5 * math.sin(t))
		w["vrc.v_dd"] = STAGGER * (0.5 + 0.5 * math.sin(t * 0.63 + 1))
		ease["vrc.v_aa"], ease["vrc.v_dd"] = 6, 6
	end

	ctx.blink = lid
	ease.Blink = math.huge
end
