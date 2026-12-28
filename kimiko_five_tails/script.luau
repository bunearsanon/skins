-- Kimiko Five-Tails: the things Jason and Lucia wear, fitted to a fox's head.
-- Runs while Options > Accessories > Show Worn is on for her. The pack has no `on_face`: her face stays with the plugin.
-- Offsets are metres from where the game has the piece: X to her left, Y back, Z up. Turns are degrees.

-- Headphones pushed down around the neck: they keep their place there and the ears stay up.
local AROUND_NECK = 0x83CF9B1B
-- The game's plain over-ear headphones, for whoever wears earbuds: a fox has nowhere to put those.
local OVER_EAR_JASON, OVER_EAR_LUCIA = 0x4EE0229D, 0x720B787B

-- The bones of the pack that hats and headphones need (`pipeline/blender/headwear.py`, which prints these numbers).
-- Hair above the rim of a hat, and what a helmet covers besides: shrunk to a point it lies inside the skull.
local CROWN = { scale = 0.01, offset = { 0.07, 0.01, 0.055 } }
local NAPE = { scale = 0.01, offset = { -0.07, 0.01, 0.055 } }
-- Short hair for where a hat leaves the skull bare: the opening of a cap worn backwards, the middle of a visor.
local SHORT_HAIR = { scale = 5, offset = { 0, 0.4, 0 } }
-- Upright ears and tufts into the skull, the laid-back pair with its small tufts out of it.
local EARS_BACK = {
	EarRig_L_Canal = { scale = 0.01, offset = { -0.03, 0.01, 0.045 } },
	EarRig_R_Canal = { scale = 0.01, offset = { 0.03, 0.01, 0.045 } },
	EarRig_L_Top = { scale = 0.01 },
	EarRig_R_Top = { scale = 0.01 },
	EarRig_R_Inner = { scale = 5, offset = { -0.2972, -0.0204, -0.2280 } },
}
-- Hair that closes the notch of the upright ear.
local LOCKS = { scale = 5, offset = { -0.1808, -0.4600, -0.8400 } }
-- Every hat, cap, beanie and helmet of the game on her skull.
local SKULL_JASON = { mode = "vanilla", bone = "BM_Head", offset = { 0, 0.013, 0 }, scale = 1.27 }
local SKULL_LUCIA = { mode = "vanilla", bone = "BM_Head", offset = { 0, 0.012, 0.001 }, scale = 1.25 }

function on_accessories(ctx)
	local worn, draw = ctx.worn, ctx.draw
	local lucia = ctx.female

	local skull = if lucia then SKULL_LUCIA else SKULL_JASON

	-- Hats sit low and press the hair flat; the upright ears and their tufts come out through them.
	if worn.hats then
		draw.hats = skull
		ctx.bones.EarRig_R_Lobe = CROWN
		ctx.bones.BM_Occipitalis = SHORT_HAIR
	end
	if worn.helmets then
		draw.helmets = skull
		ctx.bones.EarRig_R_Lobe = CROWN
		ctx.bones.EarRig_L_Lobe = NAPE
	end

	local phones = worn.headphones
	if phones and phones.style ~= "earbuds" and phones.variant == AROUND_NECK then
		draw.headphones = "vanilla"
	elseif phones and not worn.helmets then
		-- Cups over the ear canals, which sit higher and further out than a human's; a little lower and flatter over a hat.
		local low = if worn.hats then 0.055 else 0.06
		local high = if worn.hats then 0.96 else 0.98
		local fit = {
			mode = "vanilla",
			bone = "BM_Head",
			offset = { 0, 0.004, if lucia then low else low + 0.01 },
			scale = { if lucia then 1.40 else 1.42, 1.15, high },
		}
		if phones.style == "earbuds" then
			fit.item_male, fit.item_female = OVER_EAR_JASON, OVER_EAR_LUCIA
		end
		draw.headphones = fit
		for bone, move in EARS_BACK do
			ctx.bones[bone] = move
		end
		if not worn.hats then
			ctx.bones.MH_R_JawFlexIn = LOCKS
		end
	end

	-- Forward and down onto the snout, wide enough for the temples.
	if worn.eyewear then
		draw.eyewear = { mode = "vanilla", bone = "BM_Head", offset = { 0, 0.004, -0.004 }, rotate = { 6, 0, 0 }, scale = { 1.3, 1.1, 1.3 } }
	end

	-- Masks and bandanas are cut for a human face, armour for a human chest: not drawn. Both still count as worn.
end
