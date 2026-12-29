-- Eye gaze animation for Meow Skulls (`Character_ChillCat`).
-- Follows GTA VI's live eye tracks (`ctx.gaze_x`, `ctx.gaze_y`) when present, and adds subtle idle glances when
-- the ped has no eye track. Attenuates during blinks and yields to menu expressions that already pose the eyes.

local GAZE_NAMES = {
	"script.Look_Left",
	"script.Look_Right",
	"script.Look_Up",
	"script.Look_Down",
}

local EYE_EXPRESSIONS = {
	"Blink",
	"Laugh",
	"Wink",
	"Sad",
	"Sleepy",
	"Side Eye",
	"Eye Roll",
}

-- Eye ease speed (per second): eyes snap quickly like real saccades.
local EYE_EASE = 40

-- Subtle idle glance state when `ctx.gaze_x` / `ctx.gaze_y` are nil.
local next_glance = 2.2
local glance_x, glance_y = 0, 0
local step_idx = 0
local PATTERN_X = { 0.35, 0.0, -0.32, 0.0, 0.28, -0.25, 0.0 }
local PATTERN_Y = { 0.06, 0.0, 0.04, -0.08, 0.0, 0.05, 0.0 }
local PATTERN_DT = { 2.6, 3.4, 2.2, 4.1, 1.9, 2.8, 3.8 }

local function eye_expression_held(held)
	for _, name in EYE_EXPRESSIONS do
		local w = held[name]
		if w and w > 0.05 then
			return true
		end
	end
	return false
end

function on_face(ctx)
	local x, y = 0, 0
	if not eye_expression_held(ctx.held) then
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

	-- Dampen gaze while eyelids are closing so lid gaze deltas do not fight a full blink.
	local open = 1 - math.clamp(ctx.blink or 0, 0, 1)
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
