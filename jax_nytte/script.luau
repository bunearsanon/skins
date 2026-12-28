-- Face of Jax (Nytte's model), pose to pose like in the show: a pose is struck fast, goes a little too far, is held, and snaps into the next.
-- Goes into the pack as `script.luau` (plugin v2.0.37 or newer). Built on `jax.luau`, whose times were measured on six clips of the show, and
-- as lively as `pomni.luau`: smiles are whole faces, the eyes jump, the mouth goes lopsided, no two sounds are alike, and a long mood changes
-- its face with the next sentence. His teeth stay clenched, also while he talks.

-- Every move starts and ends softly (see `toward`): 95 % of the way after 4.7 / speed seconds. Smaller numbers are softer.

-- Mouth: how long a shape stays at least (seconds), how fast the next one comes, and how fast he is back at the grin.
local HOLD, SNAP, RETURN = 0.10, 42, 20
-- How far the acted mouth has to open for a small and for a full shape. Below SMALL he shows the face without speech.
local SMALL, FULL, HALF = 0.10, 0.45, 0.65
-- An acted mouth often just hangs open for seconds. When it has moved less than STIR for this long, it is no speech any more.
local STIR, HANGS, SLACK_MOUTH = 0.04, 0.35, 0.25
-- With every new sound the mouth opens a bit more or less (UNEVEN) and strays to the sides (STRAY).
local UNEVEN, STRAY = 0.30, 0.45
-- Eyes and brows: a face stays at least this long. A stronger one may come after RISE. He keeps calm: with 0.55 and 0.25 here, and the next
-- face with every sentence, he changed it every 1.7 seconds over the game's talk and looked restless.
local MOOD_HOLD, RISE = 1.6, 0.8
-- How fast a face comes from the grin, how fast from another face (slower, and teeth show through his cheeks), and how fast the grin is back.
local MOOD_SNAP, FACE_SNAP, MOOD_LEAVE = 28, 48, 14
-- A new face goes too far for a moment: how far and how long.
local POP, POP_FOR = 1.07, 0.08
-- The game has to ask for a new face this long: for a stronger or another one, for a weaker one or the grin.
local WAIT_UP, WAIT_DOWN = 0.30, 0.70
-- He does not fly into a rage: a frown has to be asked for this long, and it only gets harder than the mildest one when the anger has stayed
-- that strong for HOT. A glance into the sun or a moment's knit brow stays calm.
local WAIT_ANGRY, HOT = 0.35, 0.60
-- Anger and sadness do not flip into a grin. The game drops a mood for a moment all the time, mostly while he speaks, and his plain face IS a
-- grin. So a sour face stays for LINGER after its mood is gone, then a strong one calms down to the mildest face of its mood for MELLOW, and
-- only then the grin comes, gliding (GLIDE) instead of snapping. A smile less than RECENT after a sour face has to last for WAIT_TURN first.
local LINGER, MELLOW, GLIDE, WAIT_TURN, RECENT = 0.8, 1.0, 9, 0.30, 1.5
local SOUR: { [string]: boolean } = { angry = true, sad = true }
-- Nobody makes one face forever: after this long he takes the next one of the same step, with a new sentence or at the latest after TIRED.
local RESTLESS, TIRED = 4.5, 8
-- The lids need this long to shut (seconds). Actors also keep their eyes closed for seconds: then a face opens his again after SQUINT.
local LID, SQUINT = 0.065, 0.60
-- How long a pause in his speech may be before the mouth goes back to the mood.
local PAUSE = 0.35
-- Without a mood: the grin spreads by this much and back, very slowly. His eyes jump to one side and back: seconds between two jumps, how far.
local REST_SMILE, REST_SPEED = 0.35, 0.45
local DART_MIN, DART_MORE, DART = 1.0, 2.0, 0.9
-- The grin leans towards the glance, or a little to a side of its own choice, and in speech to one side for a whole sentence.
local LEAN_GLANCE, LEAN, LEAN_SPEED = 0.95, 0.60, 9
local ASIDE = { 0.4, 0.9, 0.5, -0.8, 1.0, -0.4 }

-- WHICH FACE COMES WHEN. For each mood of the game a list of steps: `from` is how strong the mood has to be (0 to 1), `faces` are the faces for
-- it. They take turns, one each time. A name that is there twice comes twice as often. This is the place to swap faces: any name from FACES
-- works. A step with `every` is a rare one: at most once in so many seconds, and never longer than TIRED. `CHAT` is for sentences without a
-- mood: `false` is the plain grin.
local WHEN: { [string]: { { from: number, faces: { string }, every: number? } } } = {
	smile = {
		{ from = 0, faces = { "Joy" } },
		{ from = 0.55, faces = { "DoIt", "Joy", "Drunk" } },
	},
	angry = {
		{ from = 0, faces = { "LessUpset", "Miserable" } },
		{ from = 0.65, faces = { "Angry", "Sulking" } },
		{ from = 0.90, faces = { "Mad150", "Mad200", "Angry" } }, -- Mad200 bares all teeth, like a grin: it only comes from a grin, never from a frown
	},
	sad = {
		{ from = 0, faces = { "Worried", "Confused" } },
		{ from = 0.50, faces = { "SadWorried", "Worried", "SadWorried", "Sad" } },
		{ from = 0.85, faces = { "SadWorried", "Sad" } },
	},
	surprised = {
		{ from = 0, faces = { "Surprised" } },
		{ from = 0.95, faces = { "Scared" }, every = 300 },
	},
}
local CHAT: { string | boolean } = { false, false, "Sly", false } -- no frown without a mood
-- A step is only left when the mood is this much weaker, or he would twitch between two faces.
local SLACK = 0.12

-- Every one of these has mouths of its own to speak with (`vrc.v_<name>_open`, `_small`, `_wide`) and its own blink (`_shut`).
-- ears: 0 upright, 0.5 half down, 1 the droopy V over his face. aside: both ears bent over to one side, all the way or not at all: half of it
-- makes their tips thin. Off since plugin v2.0.53 (EARS_ASIDE): they looked curled up. The wheel still has them.
-- grin: shows his teeth from corner to corner.
local EARS_ASIDE = false
type Face = { shape: string, ears: number, aside: boolean?, grin: boolean? }
local FACES: { [string]: Face } = {
	Joy = { shape = "Mouth_Joy", ears = 0, grin = true },
	Sly = { shape = "Mouth_Sly", ears = 0, grin = true },
	DoIt = { shape = "Mouth_DoIt", ears = 0, grin = true },
	Drunk = { shape = "Mouth_Drunk", ears = 0, aside = true, grin = true },
	LessUpset = { shape = "Mouth_LessUpset", ears = 0 },
	Miserable = { shape = "Mouth_Miserable", ears = 0.35 },
	Angry = { shape = "Angry", ears = 0.25 },
	Sulking = { shape = "Mouth_Sulking", ears = 0, aside = true },
	Mad150 = { shape = "Mouth_Mad150", ears = 0.10 },
	Mad200 = { shape = "Mouth_Mad200", ears = 0.10, grin = true },
	Worried = { shape = "Mouth_Worried", ears = 0.55 },
	Confused = { shape = "Mouth_Confused", ears = 0, aside = true },
	Sad = { shape = "Sad", ears = 0.85 },
	Scared = { shape = "Mouth_Scared", ears = 0.40 },
	SadWorried = { shape = "Mouth_SadWorried", ears = 0.75 },
	Surprised = { shape = "Surprised", ears = 0, grin = true },
}
local SOUR_FACE: { [string]: boolean } = {} -- the faces of anger and sadness
for name in SOUR do
	for _, s in WHEN[name] do
		for _, f in s.faces do
			SOUR_FACE[f] = true
		end
	end
end
local EAR_SPEED = 13
local MOUTHS = { aa = "_open", oh = "_open", ou = "_small", ch = "_small", ff = "_small", e = "_wide", ih = "_wide", dd = "_wide", ss = "_wide" }
local VOICES = { "_open", "_small", "_wide" }
local VISEMES = { "aa", "oh", "e", "ih", "ou", "dd", "ff", "ss", "ch" }

local mouth = { shape = "aa", level = 0, age = 1 }
local mood: string?, step = nil, 0
local face: string?, face_age = nil, 1 -- one of FACES, or nil for the grin
local from_face = false -- the face before this one was no grin either
local gliding = false -- this one follows a sour face and is a grin
local since_sour = math.huge -- seconds since the last sour mood
local mellow = false -- the mood is gone and he is calming down
local gone = 0 -- how long the game has asked for no mood
local asked, asked_for = "", 0 -- what the game asks for now, and for how long
local hot = 0 -- how long the anger has been past the mildest faces
local rested = math.huge -- seconds since the last face of a step with `every`
local turn: { [string]: number } = {}
local quiet, lid, shut = 1, 0, 0
local usual, still = 0, 0 -- where the acted mouth has been lately, and for how long it has stayed there
local sounds, stray, size = 0, 0, 1 -- sounds so far, and what chance gave the present one
local sentence, was_talking = 1, false
local dart, dart_at, darts, lean = 0, 1, 0, 0
local soft: { [string]: number } = {} -- the targets, eased once; the plugin eases towards them a second time
local ears, aside = 0, 0

local function eased(from: number, to: number, speed: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-speed * dt))
end

-- The same numbers every time, 0..1, that look like chance.
local function chance(n: number): number
	local x = math.sin(n * 12.9898) * 43758.5453
	return x - math.floor(x)
end

-- The step of the mood `name` at this strength, coming from step `now` (0: another mood before).
local function step_for(name: string, strength: number, now: number): number
	local best = 1
	for i, s in WHEN[name] do
		local may = not s.every or (if i == now then face_age < TIRED else rested >= s.every)
		if may and strength >= s.from - (if i <= now then SLACK else 0) then
			best = i
		end
	end
	return best
end

local function frowns(name: string?): boolean
	return name ~= nil and not FACES[name].grin
end

-- The next face of a list, and never the one he already makes. In a sour mood a frown does not turn into bared teeth.
local function next_of(key: string, list: { any }, sour: boolean?): any
	for _ = 1, #list do
		turn[key] = (turn[key] or 0) % #list + 1
		local name = list[turn[key]]
		if name ~= face and not (sour and frowns(face) and not frowns(name)) then
			return name or nil
		end
	end
	return face
end

local function strike(name: string?)
	if name ~= face then
		from_face = face ~= nil
		gliding = SOUR_FACE[face or ""] == true and not frowns(name)
		face, face_age = name, 0
	end
end

function on_face(ctx)
	local w, ease, dt = ctx.weights, ctx.ease, ctx.dt
	local function toward(name: string, target: number, speed: number)
		if w[name] then
			soft[name] = eased(soft[name] or 0, target, speed, dt)
			w[name], ease[name] = soft[name], speed
		end
	end

	-- A face from the wheel stays as it is. Ears from the wheel are no face: he goes on acting with them.
	local chosen, idle = false, ctx.idle or not ctx.acting
	for name in ctx.held do
		chosen = chosen or not string.find(name, "Ears", 1, true)
	end

	-- Speech: is it any, and does a new sentence begin?
	usual = eased(usual, ctx.open, 6, dt)
	still = if math.abs(ctx.open - usual) < STIR then still + dt else 0
	quiet = if ctx.open >= SMALL and still < HANGS then 0 else quiet + dt
	local talking = quiet < PAUSE
	local begins = talking and not was_talking
	was_talking = talking
	if begins then
		sentence += 1
	end

	-- Which face. `ctx.moods` is the acting itself: the weights are already turned down for speech.
	face_age += dt
	rested += dt
	gone = if ctx.mood and WHEN[ctx.mood] and not idle then 0 else gone + dt
	local sour = mood ~= nil and SOUR[mood] == true
	since_sour = if sour then 0 else since_sour + dt
	if sour and not chosen and gone > 0 and gone < LINGER + (if step > 1 or mellow then MELLOW else 0) then
		if gone >= LINGER and step > 1 then
			step, mellow = 1, true
			strike(next_of(mood .. 1, WHEN[mood][1].faces, true))
		end
	elseif chosen or idle then
		strike(nil)
		mood, step, mellow, face_age = nil, 0, false, math.max(face_age, if chosen then MOOD_HOLD else 0)
	else
		local now: string? = if ctx.mood and WHEN[ctx.mood] then ctx.mood else nil
		local want = if now then step_for(now, ctx.moods[now] or 0, if now == mood then step else 0) else 0
		hot = if now == "angry" and want > 1 then hot + dt else 0
		if now == "angry" and want > 1 and hot < HOT and not (mood == "angry" and step > 1) then
			want = 1
		end
		local key = (now or "") .. want
		asked_for = if key == asked then asked_for + dt else 0
		asked = key
		local up = now ~= nil and (now ~= mood or want > step)
		local wait = if now == "smile" and since_sour < RECENT then WAIT_TURN
			elseif now == "angry" and now ~= mood then WAIT_ANGRY
			elseif up then WAIT_UP
			else WAIT_DOWN
		if (now ~= mood or want ~= step) and face_age >= (if now == mood and up then RISE else MOOD_HOLD) and asked_for >= wait then
			mood, step, mellow = now, want, false
			if now and WHEN[now][want].every then
				rested = 0
			end
			strike(if now then next_of(key, WHEN[now][want].faces, SOUR[now]) else nil)
		elseif mood and ((begins and face_age > RESTLESS) or face_age > TIRED) then
			strike(next_of(mood .. step, WHEN[mood][step].faces, sour))
		elseif not mood and begins and face_age > RESTLESS then
			strike(next_of("chat", CHAT) or nil)
		elseif not mood and face and not talking and quiet > PAUSE * 2 and face_age > MOOD_HOLD then
			strike(nil) -- the sentence is over
		end
	end
	local pose = if face then FACES[face] else nil

	-- Lids: open or shut, with four frames on the way
	shut = if ctx.blink > 0.5 then shut + dt else 0
	lid = math.clamp(lid + (if shut > 0 and not (pose and shut > SQUINT) then dt else -dt) / LID, 0, 1)
	local lids = lid * lid * (3 - 2 * lid)

	-- Sounds
	mouth.age += dt
	local now = if ctx.open < SMALL then 0 elseif ctx.open < FULL then HALF else 1
	if now > 0 and still > HANGS then
		now = SLACK_MOUTH
	end
	if mouth.age >= HOLD and (now ~= mouth.level or (now > 0 and ctx.viseme ~= mouth.shape)) then
		mouth.shape, mouth.level, mouth.age = ctx.viseme or mouth.shape, now, 0
		sounds += 1
		stray, size = (chance(sounds) * 2 - 1) * STRAY, 1 - UNEVEN * chance(sounds + 0.5)
	end
	local open = mouth.level * size
	for _, v in VISEMES do -- over the grin
		local name = "vrc.v_" .. v
		if not ctx.held[name] then
			toward(name, if v == mouth.shape and not pose then open else 0, if pose then FACE_SNAP elseif mouth.level > 0 then SNAP else RETURN)
		end
	end

	local glides = gliding and face_age < 5.5 / GLIDE
	-- The faces. The four mouths of one face share everything else and always add up to one, so eyes and brows hold still while he talks.
	for name, f in FACES do
		local voice = "vrc.v_" .. string.lower(name)
		if not w[f.shape] or not w[voice .. "_open"] then
			continue
		end
		if chosen then
			soft[f.shape] = w[f.shape]
			for _, part in VOICES do
				soft[voice .. part] = w[voice .. part]
			end
			continue
		end
		local on = name == face
		local all = if on then (if face_age < POP_FOR and not gliding then POP else 1) else 0
		local speed = if glides then GLIDE
			elseif on then (if face_age < 0.25 then (if from_face then FACE_SNAP else MOOD_SNAP) elseif mouth.level > 0 then SNAP else RETURN)
			elseif face then FACE_SNAP -- one face goes as fast as the next one comes
			else MOOD_LEAVE
		toward(f.shape, all * (1 - open), speed)
		for _, part in VOICES do
			toward(voice .. part, if MOUTHS[mouth.shape] == part then all * open else 0, speed)
		end
		w[voice .. "_shut"] = if on then lids else 0
		ease[voice .. "_shut"] = if on then math.huge else 60
	end

	-- At rest and in plain speech: the grin breathes, the eyes jump and look, the mouth goes lopsided.
	if ctx.time >= dart_at then
		darts += 1
		dart_at = ctx.time + DART_MIN + DART_MORE * chance(darts)
		dart = if dart ~= 0 or chance(darts + 0.5) < 0.30 then 0 elseif chance(darts + 0.25) < 0.5 then -1 else 1
		lean = if dart ~= 0 then dart * LEAN_GLANCE elseif chance(darts + 0.75) < 0.4 then 0 elseif chance(darts + 0.15) < 0.5 then -LEAN else LEAN
	end
	if chosen then
		soft.Smile, soft.Look_Left, soft.Look_Right, soft.Talk_Aside, soft.Talk_Aside_Left = w.Smile, 0, 0, 0, 0
	else
		toward("Smile", if pose or talking then 0 else REST_SMILE * (0.5 + 0.5 * math.sin(ctx.time * REST_SPEED)), 6)
		local look = if pose then 0 else dart * DART
		local slip = if pose then 0 elseif talking then ASIDE[sentence % #ASIDE + 1] + stray else lean
		local speed = if pose then FACE_SNAP elseif talking then 18 else LEAN_SPEED
		toward("Look_Left", math.max(-look, 0), 50)
		toward("Look_Right", math.max(look, 0), 50)
		toward("Talk_Aside", math.clamp(slip, 0, 1), speed)
		toward("Talk_Aside_Left", math.clamp(-slip, 0, 1), speed)
	end

	-- Ears. A blendshape moves in a straight line, so they go down through the half-way shape and do not shrink on the way.
	if w["Tilted Ears"] and w["Droopy Ears"] then
		local target = math.max(0.5 * (ctx.held["Tilted Ears"] or 0), ctx.held["Droopy Ears"] or 0, if pose then pose.ears else 0)
		for _, f in FACES do -- picked on the wheel
			if (ctx.held[f.shape] or 0) > 0.5 then
				target = math.max(target, f.ears)
			end
		end
		ears = eased(ears, target, EAR_SPEED, dt)
		w["Tilted Ears"], w["Droopy Ears"] = 1 - math.abs(2 * ears - 1), math.max(2 * ears - 1, 0)
		ease["Tilted Ears"], ease["Droopy Ears"] = EAR_SPEED * 2, EAR_SPEED * 2
	end
	if w["Ears Aside"] then
		aside = eased(aside, math.max(ctx.held["Ears Aside"] or 0, if EARS_ASIDE and pose and pose.aside then 1 else 0), EAR_SPEED, dt)
		w["Ears Aside"], ease["Ears Aside"] = aside, EAR_SPEED * 2
	end

	ctx.blink = if pose then 0 else lids -- over the grin; the faces have their own
	ease.Blink = math.huge
end
