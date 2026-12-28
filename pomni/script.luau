-- Pomni's face (Nytte's model), pose to pose like in the show: calm at rest, a pose is struck fast, held, and let go again.
-- Goes into the pack as `script.luau` (plugin v2.0.37 or newer). Built on `jax.luau`, whose times were measured on six clips of the show.
-- Each mood has a mild and a strong face. While nothing happens she has her calm face and never a grimace.

-- Mouth: how long a shape stays at least (seconds), and how fast the next one comes. Smaller speeds are softer.
local HOLD, SNAP, SHUT = 0.09, 42, 55
-- Below SMALL the acted lips are shut. From FULL on a sound gets a full shape, below it HALF of one.
local SMALL, FULL, HALF = 0.10, 0.50, 0.85
-- The acted mouth hangs half open for seconds and only wavers with the sounds, so hers follows the MOVEMENT: a sound begins when the acted
-- mouth rises this far above its last low, and ends when it has come down by FALL from its last high. The low and the high drift after it
-- (per second), so a mouth that hangs still, a silent laugh or a breath ends with shut lips.
local RISE, FALL, DRIFT = 0.022, 0.022, 4.5
-- Open for at most this long without a new rise. A new sound shape in between counts as one, after lips shut for GAP.
local LONGEST, GAP = 0.26, 0.08
-- Wide open from here on it is a long vowel and may last longer, unless she laughs.
local WIDE, LONG_VOWEL = 0.75, 0.60
-- A shout: anger or panic, and the acted mouth wide open. A tall round O at full strength, for as long as it stays that wide.
local SHOUT, SHOUT_ENDS, SHOUT_MOOD, SHOUT_HOLD = 0.60, 0.42, 0.30, 0.16
-- Between two words of a shout the O comes down to this, when the acted mouth is this much below its last high.
-- TREMBLE: a long shout is never quite still.
local SHOUT_LOW, SHOUT_DIP, TREMBLE = 0.55, 0.10, 0.08
-- Moods: held at least this long, how fast they come and go. A new pose goes a little too far for a moment.
local MOOD_HOLD, MOOD_SNAP, MOOD_LEAVE, POP_FOR = 0.50, 28, 13, 0.08
-- From here on a mood gets its strong face. It takes LESS to stay there. Faint acting shows only part of the mild face.
local STRONG, LESS, FAINT, MILD = 0.55, 0.20, 0.25, 0.70
-- The black lids: seconds to shut, and seconds between two blinks where the plugin leaves them to us.
local LID, BLINK_EVERY, BLINK_FOR = 0.065, 3.9, 0.12
-- How long a pause in her speech may be before the mouth goes back to the mood.
local PAUSE = 0.35
-- How much of a smile she keeps while she talks happily.
local SMILE_WHILE_HAPPY = 0.40
-- At rest: the lips curl up by this much and back, very slowly.
local REST_SMILE, REST_SPEED = 0.12, 0.45
-- Her eyes jump to one side and back: seconds between two jumps, and how far (1 = to the rim).
local DART_MIN, DART_MORE, DART = 1.3, 2.4, 0.75
-- Her mouth slips to one side while she talks, for whole sentences. Minus is the other side.
local ASIDE = { 0.3, 0.9, 0.5, -0.7, 1.0, -0.3 }
-- Strength of her speech shapes. With this her lips open a third less than with 1 (measured between the lips on the game's clips;
-- a sound is so short that it does not quite get there).
local SPEECH = 0.70
-- Her lower lids: pushed up while she is happy, smiles or talks, black and round as in the show. 1 = up to her pupils. They come fast and sink slowly.
local LIDS_HAPPY, LIDS_SMILE, LIDS_TALK, LIDS_SPEED, LIDS_SINK = 1.0, 0.85, 0.50, 16, 5
-- With every new sound it also strays a little from there, and opens a bit more or less: STRAY to the sides, UNEVEN in size.
local STRAY, UNEVEN = 0.45, 0.30
-- At rest it leans as well: towards her glance, or a little to a side of its own choice. How far, and how slowly.
local LEAN_GLANCE, LEAN, LEAN_SPEED = 0.95, 0.55, 9
-- The scribble eyes are drawn anew this often in a second (nine drawings, `Mouth_Scribble` and `Scribble_1` to `Scribble_8`).
local REDRAW = 8
-- They come by themselves after this much panic, added up over pauses of up to PANIC_GAP, and stay for SCRIBBLE_FOR. In the game's
-- clips a single panic lasts 0.5 to 1.2 seconds.
local PANIC_LONG, PANIC_GAP, SCRIBBLE_FOR = 1.0, 2.0, 1.8
-- What stays of a face from the wheel while she talks, and how strong the speech is on top.
local WHEEL_TALK, WHEEL_SPEECH = 0.85, 0.70

-- talk: strength of the pose while she speaks. speech: strength of the mouth shapes on top. pop: how far it goes too far.
-- aside: room for the mouth to slip further to the side. dart: room for the eyes.
type Pose = { shape: string, talk: number, speech: number, pop: number, aside: number, dart: number }
local POSES: { [string]: Pose } = {
	smile = { shape = "Smile", talk = 0.80, speech = 1.00, pop = 1.05, aside = 0.6, dart = 0.8 },
	happy = { shape = "Happy", talk = 0.476, speech = 0.85, pop = 1.08, aside = 0.6, dart = 0.5 },
	worried = { shape = "Worried", talk = 0.90, speech = 0.80, pop = 1.05, aside = 0.4, dart = 0.5 },
	sad = { shape = "Sad", talk = 0.85, speech = 0.75, pop = 1.04, aside = 0.4, dart = 0.3 },
	angry = { shape = "Angry", talk = 0.85, speech = 0.85, pop = 1.06, aside = 0.4, dart = 0.3 },
	furious = { shape = "Furious", talk = 0.80, speech = 0.70, pop = 1.10, aside = 0, dart = 0 },
	surprised = { shape = "Surprised", talk = 0.90, speech = 0.90, pop = 1.12, aside = 0.5, dart = 0.3 },
	panic = { shape = "Panic", talk = 0.80, speech = 0.65, pop = 1.12, aside = 0, dart = 0 },
}
local MILDER = { smile = "smile", sad = "worried", angry = "angry", surprised = "surprised" }
local STRONGER = { smile = "happy", sad = "sad", angry = "furious", surprised = "panic" }
-- How much further than usual the lids have to go to shut over a face: taller eyes need more, lowered lids less (`lids.py`).
local LIDS: { [string]: number } = {
	Happy = 0.03,
	Sad = 0.00,
	Angry = -0.06,
	Furious = 0.05,
	Surprised = 0.12,
	Panic = 0.14,
	Mouth_Manic = -0.62,
	Mouth_Nervous = 0.06,
	Mouth_Scribble = 0.10,
	Mouth_Pinwheel = 0.06,
	Mouth_Scream = 0.20,
	Mouth_Shocked = 0.18,
	Mouth_Deadpan = -0.46,
	Mouth_SideEye = -0.30,
	Mouth_Smirk = -0.02,
	Mouth_Eager = -0.17,
	Mouth_Sigh = -1.24,
	Mouth_Guilty = -0.47,
	Mouth_Uneasy = 0.10,
}
local LID_REST, LID_WAY = 1.12, 1.24
-- What takes the open mouth of a face away, for shut lips between two sounds and to make room for the O of a shout; how much of a frown
-- her shut lips keep, and the strength of the sounds in between. (Pack `_v8` or newer. Without these shapes such a face keeps its mouth.)
-- gapes: with nothing said her mouth hangs open in this face while the acted one does.
type Hush = { shape: string, frown: number, speech: number, gapes: boolean? }
local HUSH: { [string]: Hush } = {
	worried = { shape = "Hush_Worry", frown = 0.5, speech = 1.0 },
	angry = { shape = "Hush_Cross", frown = 1, speech = 1.3 },
	furious = { shape = "Hush_Rage", frown = 1, speech = 1.4 },
	surprised = { shape = "Hush_Gasp", frown = 0, speech = 1.0, gapes = true },
	panic = { shape = "Hush_Fright", frown = 0.7, speech = 1.3, gapes = true },
}
-- Lids that belong to a face are shapes of their own, so that a blink can take over from them
local OWN_LIDS: { [string]: string } = { Sad = "Heavy_Lids", Angry = "Stern_Lids", Furious = "Squint_Lids" }
local VISEMES = { "aa", "oh", "e", "ih", "ou", "dd", "ff", "ss", "ch" }

local mouth = { shape = "aa", level = 0, age = 1 }
local mood: string?, mood_age, strong = nil, 1, false
local quiet, lid = 1, 0
local low, high = 0, 0 -- between these the acted mouth has moved lately
local said: string? = nil -- the acted sound shape of the frame before
local shout, shout_age = false, 1
local hushed: { [string]: number } = {} -- 1 = the open mouth of this face is taken away
local sounds, stray, size = 0, 0, 1 -- sounds so far, and what chance gave the present one
local sentence, dart, dart_at, darts, lean = 1, 0, 1, 0, 0
local was_talking = false
local chosen: string? = nil
local panic, calm, scribble = 0, 0, 0 -- seconds of panic so far, seconds since it paused, seconds of scribble eyes still owed
local soft: { [string]: number } = {} -- the targets, eased once; the plugin eases towards them a second time

-- The same numbers every time, 0..1, that look like chance.
local function chance(n: number): number
	local x = math.sin(n * 12.9898) * 43758.5453
	return x - math.floor(x)
end

function on_face(ctx)
	local w, ease, dt = ctx.weights, ctx.ease, ctx.dt
	local function toward(name: string, target: number, speed: number)
		if w[name] then
			local from = soft[name] or 0
			soft[name] = from + (target - from) * (1 - math.exp(-speed * dt))
			w[name], ease[name] = soft[name], speed
		end
	end

	-- Speech: is there a sound right now? `mouth.level` is 0 for shut lips.
	mouth.age += dt
	shout_age += dt
	low = if ctx.open < low then ctx.open else low + (ctx.open - low) * (1 - math.exp(-DRIFT * dt))
	high = if ctx.open > high then ctx.open else high + (ctx.open - high) * (1 - math.exp(-DRIFT * dt))
	local rising = ctx.open > SMALL and ctx.open - low > RISE
	local new_sound = ctx.open > SMALL and ctx.viseme ~= said
	said = ctx.viseme
	local longest = if ctx.open > WIDE and ctx.mood ~= "smile" then LONG_VOWEL else LONGEST
	if mouth.level == 0 then
		if (rising or new_sound) and mouth.age >= GAP then
			mouth.shape, mouth.level, mouth.age = ctx.viseme or mouth.shape, if ctx.open < FULL then HALF else 1, 0
			low, high = math.max(low, ctx.open - RISE), ctx.open
			sounds += 1
			stray, size = (chance(sounds) * 2 - 1) * STRAY, 1 - UNEVEN * chance(sounds + 0.5)
		end
	elseif mouth.age >= HOLD and (ctx.open < SMALL or high - ctx.open > FALL or new_sound or mouth.age > longest) then
		mouth.level, mouth.age = 0, 0
		low = ctx.open
	end
	quiet = if mouth.level > 0 then 0 else quiet + dt
	local talking = quiet < PAUSE
	if talking and not was_talking then
		sentence += 1
	end
	was_talking = talking

	-- The wheel: one face at a time
	if chosen == nil or not ctx.held[chosen] then
		chosen = nil
		for name in ctx.held do
			if string.sub(name, 1, 6) == "Mouth_" then
				chosen = name
			end
		end
	end
	local by_hand = next(ctx.held) ~= nil

	-- Moods. `ctx.moods` is the acting itself: the weights are already turned down for speech and half-shut eyes.
	mood_age += dt
	if by_hand or ctx.idle or not ctx.acting then
		mood, mood_age, strong = nil, MOOD_HOLD, false
	elseif ctx.mood ~= mood and mood_age >= MOOD_HOLD then
		mood, mood_age, strong = ctx.mood, 0, false
	end
	local acted = if mood then ctx.moods[mood] else 0
	if mood then
		local now = acted > (if strong then STRONG - LESS else STRONG)
		if now ~= strong and (now or mood_age >= MOOD_HOLD) then
			strong, mood_age = now, 0
		end
	end
	local face = if mood then (if strong then STRONGER[mood] else MILDER[mood]) else nil
	local pose = if face then POSES[face] else nil

	-- A long panic ends in the scribble eyes
	if by_hand or ctx.idle or not ctx.acting then
		panic, calm, scribble = 0, 0, 0
	else
		if face == "panic" then
			panic, calm = panic + dt, 0
		else
			calm += dt
			if calm > PANIC_GAP then
				panic = 0
			end
		end
		if panic >= PANIC_LONG then
			panic, scribble = 0, SCRIBBLE_FOR
		else
			scribble = math.max(scribble - dt, 0)
		end
	end
	local alone = scribble > 0

	-- A shout
	local mad = if face == "panic" then 1 elseif face == "smile" or face == "happy" then 0 else ctx.moods.angry
	local wide = mad > SHOUT_MOOD and ctx.open > (if shout then SHOUT_ENDS else SHOUT) and ctx.acting and not alone and not by_hand and w.Shout_O ~= nil
	if wide ~= shout and shout_age >= (if shout then SHOUT_HOLD else 0) then
		shout, shout_age = wide, 0
	end
	if shout then
		quiet = 0
	end
	if alone then
		chosen = "Mouth_Scribble"
	end
	local amount = if alone then 1 elseif chosen then ctx.held[chosen] else 0

	for name, p in POSES do
		if ctx.held[p.shape] then
			toward(p.shape, ctx.held[p.shape] * (if talking then p.talk else 1), MOOD_SNAP)
		elseif name == face and not alone then
			local much = if strong then 1 elseif acted < FAINT then MILD else 1
			if mood_age < POP_FOR then
				much *= p.pop
			end
			if name == "happy" then -- an open laugh only while there is a sound, otherwise the shut smile below
				much = if mouth.level > 0 then p.talk else 0
			elseif talking and not shout then
				much *= p.talk
			end
			toward(p.shape, much, if name == "happy" and mouth.level == 0 then SHUT else MOOD_SNAP)
		elseif name == "smile" and face == "happy" and not alone then
			toward(p.shape, if mouth.level > 0 then SMILE_WHILE_HAPPY else 1, if mouth.level > 0 then MOOD_SNAP else SHUT)
		elseif name == "smile" and not by_hand and not mood and not talking then
			toward(p.shape, REST_SMILE * (0.5 + 0.5 * math.sin(ctx.time * REST_SPEED)), 6)
		else
			toward(p.shape, 0, MOOD_LEAVE)
		end
	end
	for name in w do
		if string.sub(name, 1, 6) == "Mouth_" then
			w[name] = if name == chosen then amount * (if talking then WHEEL_TALK else 1) else 0
			ease[name] = MOOD_SNAP
		end
	end
	if chosen == "Mouth_Scribble" then
		ease[chosen] = 60
	elseif chosen == "Mouth_Pinwheel" then
		w[chosen] = amount * (0.94 + 0.06 * math.sin(ctx.time * 7))
	end

	local drawing = if chosen == "Mouth_Scribble" then math.floor(ctx.time * REDRAW) % 9 else 0
	for i = 1, 8 do
		local name = "Scribble_" .. i
		if w[name] then
			w[name], ease[name] = if i == drawing then amount else 0, math.huge
		end
	end

	-- Shut lips between two sounds, also in faces that have an open mouth of their own. The hush follows its face weight for weight, or the
	-- old mouth would show through while the face comes and goes.
	local frown = 0
	for name, hush in HUSH do
		local shape = POSES[name].shape
		if w[hush.shape] and w[shape] then
			if by_hand then
				hushed[name] = 0
			elseif name == face then
				hushed[name] = if shout or talking or not hush.gapes or ctx.open < SMALL then 1 else 0
				if hushed[name] == 1 and not shout and mouth.level == 0 and not alone then
					frown = hush.frown
				end
			end
			w[hush.shape], ease[hush.shape] = w[shape] * (hushed[name] or 0), ease[shape]
		end
	end
	toward("Frown_Line", frown, if frown > 0 then SHUT else SNAP)
	local ring = if high - ctx.open > SHOUT_DIP then SHOUT_LOW else 1 - TREMBLE * (0.5 + 0.5 * math.sin(ctx.time * 24))
	toward("Shout_O", if shout then ring else 0, if shout then SNAP else SHUT)

	-- Lower lids
	local pushed = 0
	if chosen then
		pushed = 0
	elseif ctx.held.Happy or (face == "happy" and not by_hand) then
		pushed = LIDS_HAPPY
	elseif ctx.held.Smile or (face == "smile" and not by_hand) then
		pushed = LIDS_SMILE
	elseif talking and not by_hand and (not face or face == "worried") then
		pushed = LIDS_TALK
	end
	-- Lids: open or shut, with four frames on the way, and only as far as this face still has to go
	local shut = ctx.blink > 0.5 or (by_hand and ctx.time % BLINK_EVERY < BLINK_FOR)
	lid = math.clamp(lid + (if shut then dt else -dt) / LID, 0, 1)
	local way = LID_REST
	for name, more in LIDS do
		way += more * (if w[name] then math.min(w[name], 1) else 0)
	end
	ctx.blink = lid * lid * (3 - 2 * lid) * math.clamp(way / LID_WAY, 0, 1)
	ease.Blink = math.huge
	if not ctx.held.Lower_Lids and w.Lower_Lids then -- a blink takes over from them: both together would stick out of the rim
		toward("Lower_Lids", pushed, if pushed == 0 then LIDS_SINK else LIDS_SPEED)
		w.Lower_Lids, ease.Lower_Lids = soft.Lower_Lids * (1 - math.min(ctx.blink * LID_WAY / LID_REST, 1)), math.huge
	end
	local open = 1 - math.min(ctx.blink * LID_WAY / math.max(way, 0.01), 1)
	for name, lids in OWN_LIDS do
		if w[name] and w[lids] and not ctx.held[lids] then
			w[lids], ease[lids] = w[name] * open, if lid > 0 then math.huge else ease[name]
		end
	end

	-- Eyes: a jump, a look, and back. They stay ahead while a strong face needs them.
	if ctx.time >= dart_at then
		darts += 1
		dart_at = ctx.time + DART_MIN + DART_MORE * chance(darts)
		dart = if dart ~= 0 or chance(darts + 0.5) < 0.35 then 0 elseif chance(darts + 0.25) < 0.5 then -1 else 1
		lean = if dart ~= 0 then dart * LEAN_GLANCE elseif chance(darts + 0.75) < 0.4 then 0 elseif chance(darts + 0.15) < 0.5 then -LEAN else LEAN
	end
	local look = dart * DART * (if chosen then 0 elseif pose then pose.dart else 1)
	look *= math.max(1 - 6 * ((soft.Furious or 0) + (soft.Panic or 0)), 0) -- small pupils near the rim already: a glance on top would sink them
	if not by_hand then
		toward("Look_Left", math.max(-look, 0), 50)
		toward("Look_Right", math.max(look, 0), 50)
		local slip = if talking then (ASIDE[sentence % #ASIDE + 1] + stray) * (if pose then pose.aside else 1) elseif pose then 0 else lean
		toward("Talk_Aside", math.max(slip, 0), if talking then 18 else LEAN_SPEED)
		toward("Talk_Aside_Left", math.max(-slip, 0), if talking then 18 else LEAN_SPEED)
	end

	-- The shape of the sound
	local hush = if face and not by_hand then HUSH[face] else nil
	local speech = if chosen then WHEEL_SPEECH elseif hush and w[hush.shape] then hush.speech elseif pose then pose.speech else 1
	for _, v in VISEMES do
		local name = "vrc.v_" .. v
		if w[name] and not ctx.held[name] then
			toward(name, if v == mouth.shape and not shout then mouth.level * speech * SPEECH * size else 0, if mouth.level > 0 then SNAP else SHUT)
		end
	end
end
