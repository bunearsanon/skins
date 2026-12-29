-- Kimiko Five-Tails: the things Jason and Lucia wear, fitted to a fox's head.
-- Runs while Options > Accessories > Show Worn is on for her. The pack has no `on_face`: her face stays with the plugin.
-- Offsets are metres from where the game has the piece: X to her left, Y back, Z up. Turns are degrees.

-- Headphones pushed down around the neck: they keep their place there and the ears stay up.
local AROUND_NECK = 0x83CF9B1B
-- The game's plain over-ear headphones, for whoever wears earbuds: a fox has nowhere to put those.
local OVER_EAR_JASON, OVER_EAR_LUCIA = 0x4EE0229D, 0x720B787B

-- The bones of the pack that hats and headphones need (`pipeline/blender/headwear.py`, which prints these numbers).
-- Hair above the rim of a hat, and what a helmet covers besides: shrunk to a point it lies inside the skull.
-- Open-top visors use a 3D Biharmonic hair morph (`ctx.morphs["script.visor_fit"] = 1`, baked by `headwear.py drape`)
-- instead of radial bone-shrinking so her top hair stays lush and her back hair flows smoothly under the visor strap.
local CROWN = { scale = 0.01, offset = { 0.07, 0.01, 0.055 } }
local NAPE = { scale = 0.01, offset = { -0.07, 0.01, 0.055 } }
-- Short hair for where a hat leaves the skull bare: the opening of a cap worn backwards, the middle of a visor.
-- On `PH_Head`, which stays with the head; on a muscle helper every twitch of the neck would show five times as large.
local SHORT_HAIR = { scale = 5 }
-- The fringe, which falls over the forehead and would lie on the rim.
local FRINGE = { scale = 0.01, offset = { -0.045, 0.10, 0.20 } }
-- Under a raised mask: the tips of the cheeks and the back of the collar go in, or they come through the cloth.
local CHEEKS = { scale = 0.01, offset = { 0, -0.005, 0.015 } }
local COLLAR = { scale = 0.01, offset = { 0, 0.03, -0.09 } }
-- State of a cap worn back to front: its peak hangs over the nape.
local CAP_BACKWARDS = 0x1465A09B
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

-- Bandanas, gaiters and ski masks pulled up over the snout. Her cheeks are wider than a human's, her nose is not further out, so the cloth
-- grows sideways and keeps its depth; `mask_fit` then brings cheeks, jaw and nose of the cloth to hers.
local RAISED_JASON = {
	mode = "vanilla",
	bone = "BM_Head",
	offset = { 0, 0.0211, -0.009 },
	rotate = { 4.8, 0, 0 },
	scale = { 1.358, 1.122, 1.32 },
	mask_fit = {
		{ 0, -0.006, 0.006 }, -- middle
		{ -0.001, -0.001, 0.001 }, -- left tie
		{ 0.001, -0.001, 0.001 }, -- right tie
		{ 0.001, -0.009, 0.006 }, -- left ear
		{ -0.001, -0.009, 0.006 }, -- right ear
		{ -0.004, 0, 0.002 }, -- left jaw
		{ 0.004, 0, 0.002 }, -- right jaw
		{ 0, 0.005, 0.001 }, -- chin
		{ 0.004, 0.008, -0.022 }, -- left cheek
		{ -0.004, 0.008, -0.022 }, -- right cheek
		{ -0.005, -0.008, -0.002 }, -- left of the nose
		{ 0.005, -0.008, -0.002 }, -- right of the nose
	},
}
local RAISED_LUCIA = {
	mode = "vanilla",
	bone = "BM_Head",
	offset = { 0, 0.024, -0.015 },
	rotate = { 0, 0, 0 },
	scale = { 1.38, 1.144, 1.32 },
	mask_fit = {
		{ 0, -0.002, -0.004 }, -- middle
		{ 0, 0, 0 }, -- left tie
		{ 0, 0, 0 }, -- right tie
		{ 0.001, -0.006, 0 }, -- left ear
		{ -0.001, -0.006, 0 }, -- right ear
		{ -0.005, -0.001, 0 }, -- left jaw
		{ 0.005, -0.001, 0 }, -- right jaw
		{ 0, 0.006, 0.004 }, -- chin
		{ -0.004, -0.007, -0.012 }, -- left cheek
		{ 0.004, -0.007, -0.012 }, -- right cheek
		{ -0.004, 0, 0.006 }, -- left of the nose
		{ 0.004, 0, 0.006 }, -- right of the nose
	},
}
-- Ski masks by item, as their kind says nothing about the cut: they close over the crown and the nape, so the hair goes in as under a helmet.
local SKI_MASKS = {
	[0x0F9EAF68] = true, [0x1113520B] = true, [0x1BCDE244] = true, [0x21D9D3DE] = true, [0x222545BD] = true,
	[0x39189A55] = true, [0x3D3E0B99] = true, [0x44F79A15] = true, [0x4615BC13] = true, [0x4A623CE8] = true,
	[0x652172D2] = true, [0x6EBE21F1] = true, [0x9F80B78E] = true, [0xA726766F] = true, [0xAAC3D157] = true,
	[0xB9371D14] = true, [0xBAE12188] = true, [0xBD62256E] = true, [0xC5F31C12] = true, [0xD27FD67A] = true,
	[0xE05B6C78] = true, [0xE1DF5AC9] = true, [0xE5ED7680] = true, [0xE8317C28] = true, [0xE971E30F] = true,
	[0xEE948D0E] = true, [0xEFA389F0] = true, [0xFBB7879A] = true, [0xFF542E8D] = true,
}
-- Bandanas tied over the crown, by item. A plain one that is not raised hangs around the neck instead.
local CROWN_BANDANAS = {
	[0x13800F59] = true, [0x2166AB26] = true, [0x35D3D400] = true, [0x483A60F4] = true, [0x5DF78C6E] = true,
	[0x73A8B7D0] = true, [0x74AA0F2D] = true, [0x7D38E2CD] = true, [0x816C5357] = true, [0x82E3ABA0] = true,
	[0x89A13917] = true, [0x9165F34A] = true, [0xA1306755] = true, [0xA71F1EB8] = true, [0xA7407459] = true,
	[0xB129AF81] = true, [0xC7363498] = true, [0xCA65E545] = true, [0xD51BD063] = true, [0xE29AEB61] = true,
	[0xE40E1545] = true,
}
-- Known open-top sun visor items (fallback for older plugins; current plugin also sets `worn.hats.style == "visor"` for all `hatvisor_*` models).
local VISORS = {
	[0x24C0A1A0] = true, [0x365B44D5] = true, [0x4B3E6E9B] = true, [0x73C480D1] = true, [0x94A98158] = true,
	[0xA76826D5] = true, [0xB83F4883] = true, [0xCA04EC0E] = true, [0xDA7F0D1E] = true, [0xE707E756] = true,
	[0xEB02335A] = true,
}
-- What opens the mouth would push the chin through the cloth: shut while the lower face is covered.
local MOUTH = {
	"vrc.v_aa", "vrc.v_ch", "vrc.v_dd", "vrc.v_e", "vrc.v_ff", "vrc.v_ih", "vrc.v_kk", "vrc.v_nn", "vrc.v_oh", "vrc.v_ou", "vrc.v_pp",
	"vrc.v_rr", "vrc.v_ss", "vrc.v_th", "Happy", "Laugh", "Snarl", "Surprised", "Sleepy",
}

function on_accessories(ctx)
	local worn, draw = ctx.worn, ctx.draw
	local lucia = ctx.female

	local skull = if lucia then SKULL_LUCIA else SKULL_JASON

	-- Hats sit low and press the hair flat; the upright ears and their tufts come out through them.
	-- Open-top sun visors keep her pink top hair full and drape the hair smoothly under the 360-deg visor band via `script.visor_fit`
	-- (`headwear.py drape`), while keeping `SHORT_HAIR` on so the temple gap near the ears stays covered.
	if worn.hats then
		draw.hats = skull
		ctx.bones.MH_L_JawFlexIn = FRINGE
		ctx.bones.PH_Head = SHORT_HAIR
		local visor = worn.hats.style == "visor" or VISORS[worn.hats.item] == true
		if visor then
			ctx.morphs["script.visor_fit"] = 1
		else
			ctx.bones.EarRig_R_Lobe = CROWN
			if worn.hats.variant == CAP_BACKWARDS then
				ctx.bones.EarRig_L_Lobe = NAPE
			end
		end
	end
	if worn.helmets then
		draw.helmets = skull
		ctx.bones.EarRig_R_Lobe = CROWN
		ctx.bones.EarRig_L_Lobe = NAPE
		ctx.bones.MH_L_JawFlexIn = FRINGE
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

	local mask = worn.facewear
	if mask then
		local ski = SKI_MASKS[mask.item] == true
		local crown = not mask.raised and CROWN_BANDANAS[mask.item] == true
		if mask.raised or ski or mask.kind == "masks" then
			draw.facewear = if lucia then RAISED_LUCIA else RAISED_JASON
			for _, name in MOUTH do
				ctx.morphs[name] = 0
			end
		elseif crown then
			draw.facewear = skull
		else
			draw.facewear = "vanilla" -- pulled down around the neck
		end
		if mask.raised or ski or mask.kind == "masks" then
			ctx.bones.PH_Headphone = CHEEKS
		end
		if mask.raised or ski then
			ctx.bones.PH_ScubaMask = COLLAR
		end
		if ski or crown then
			ctx.bones.EarRig_R_Lobe = CROWN
			ctx.bones.MH_L_JawFlexIn = FRINGE
		end
		if ski then
			ctx.bones.EarRig_L_Lobe = NAPE
		elseif crown then
			ctx.bones.PH_Head = SHORT_HAIR -- not under a ski mask, which hides the skull and lies closer
		end
	end

	-- Armour is cut for a human chest: not drawn, but it still counts as worn.
end
