-- Runtime eye tracking for Selkie.
-- Drives her separate pupil meshes (`script.Look_Left`, `script.Look_Right`, `script.Look_Up`, `script.Look_Down`)
-- directly from GTA VI's live eye tracks (`ctx.gaze_x`, `ctx.gaze_y`), with subtle idle glances when no eye tracks
-- are present. Dampens during blinks and yields when an expression card replaces both eyes.

local GAZE_NAMES = {
	"script.Look_Left",
	"script.Look_Right",
	"script.Look_Up",
	"script.Look_Down",
}

-- Expressions that lift replacement eye cards over both eyes (`Mouth_Tongue_Out` and `Mouth_Wink` keep open eyes).
local BOTH_EYE_EXPRESSIONS = {
	"Mouth_Grin",
	"Mouth_Happy",
	"Mouth_Laugh",
	"Mouth_Angry",
	"Mouth_Furious",
	"Mouth_Sad",
	"Mouth_Surprised",
	"Mouth_Shocked",
	"Mouth_Dazed",
	"Mouth_Unimpressed",
	"Mouth_Side_Eye",
	"Mouth_Cheeky",
	"Mouth_Sleepy",
}

-- Eye ease speed (per second): crisp saccades.
local EYE_EASE = 40

-- Subtle idle glance state when `ctx.gaze_x` / `ctx.gaze_y` are nil.
local next_glance = 2.0
local glance_x, glance_y = 0, 0
local step_idx = 0
local PATTERN_X = { 0.42, 0.0, -0.38, 0.0, 0.34, -0.30, 0.0 }
local PATTERN_Y = { 0.08, 0.0, 0.05, -0.10, 0.0, 0.06, 0.0 }
local PATTERN_DT = { 2.4, 3.2, 2.1, 3.8, 1.9, 2.7, 3.5 }

-- Snap binary sprite eye-expression cards to 0 or 1 so intermediate weights (~0.28..0.51)
-- never retract the dynamic pupils behind the white sclera before the expression card emerges.
local function snap_eye_cards(ctx)
	local covered = false
	for _, name in BOTH_EYE_EXPRESSIONS do
		local h = ctx.held[name]
		if h and h > 0.05 then
			ctx.weights[name] = 1
			ctx.ease[name] = math.huge
			covered = true
		else
			local w = ctx.weights[name]
			if w ~= nil then
				if w >= 0.45 then
					ctx.weights[name] = 1
					covered = true
				else
					ctx.weights[name] = 0
				end
				ctx.ease[name] = math.huge
			end
		end
	end
	return covered
end

function on_face(ctx)
	local x, y = 0, 0
	if not snap_eye_cards(ctx) then
		if ctx.gaze_x ~= nil or ctx.gaze_y ~= nil then
			x = math.clamp(ctx.gaze_x or 0, -1, 1)
			y = math.clamp(ctx.gaze_y or 0, -1, 1)
			glance_x, glance_y = 0, 0
			next_glance = ctx.time + 2.5
		elseif not ctx.acting then
			if ctx.time >= next_glance then
				step_idx = (step_idx % #PATTERN_X) + 1
				glance_x = PATTERN_X[step_idx]
				glance_y = PATTERN_Y[step_idx]
				next_glance = ctx.time + PATTERN_DT[step_idx]
			end
			x, y = glance_x, glance_y
		end
	end

	-- Keep diagonal gaze inside the round sclera.
	local r = math.sqrt(x * x + y * y)
	if r > 1 then
		x /= r
		y /= r
	end

	-- Selkie's blink is a binary sprite card: snap partial blink weights cleanly so lids never fight sclera/pupils.
	local blink = math.clamp(ctx.blink or 0, 0, 1)
	if blink >= 0.35 then
		ctx.blink = 1
		blink = 1
	elseif blink > 0 then
		ctx.blink = 0
		blink = 0
	end
	ctx.ease.Blink = math.huge

	-- Dampen gaze while eyelids close.
	local open = 1 - blink
	x *= open
	y *= open

	ctx.weights["script.Look_Left"] = math.max(x, 0)
	ctx.weights["script.Look_Right"] = math.max(-x, 0)
	ctx.weights["script.Look_Up"] = math.max(y, 0)
	ctx.weights["script.Look_Down"] = math.max(-y, 0)
	for _, name in GAZE_NAMES do
		ctx.ease[name] = EYE_EASE
	end
end
