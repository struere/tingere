--!strict
-- Color space conversions, codecs, and perceptual operations.

local Loader = require("../Harness/Loader")
local Gate = require("../Harness/Gate")
local finished = Gate.watchdog()
local roblox = require("@lune/roblox")

local Color3 = roblox.Color3
local Tingere = Loader.new():require("src/init.luau")

local function approx(a: number, b: number, eps: number, label: string)
	assert(math.abs(a - b) <= eps, `{label}: expected {b} (+/- {eps}), got {a} (diff {math.abs(a - b)})`)
end

local function approxColor(a: any, b: any, eps: number, label: string)
	approx(a.R, b.R, eps, `{label}.R`)
	approx(a.G, b.G, eps, `{label}.G`)
	approx(a.B, b.B, eps, `{label}.B`)
end

local function hueDiff(h1: number, h2: number): number
	local d = math.abs(h1 - h2) % 360
	return if d > 180 then 360 - d else d
end

-- 1. Module metadata and immutability
do
	assert(type(Tingere.VERSION) == "string" and #Tingere.VERSION > 0, "VERSION is non-empty string")
	assert(table.isfrozen(Tingere), "module table is frozen")
end

-- 2. Hex codecs (fromHex, tryFromHex, toHex)
do
	local orange = Color3.fromRGB(255, 136, 0)
	approxColor(Tingere.fromHex("#FF8800"), orange, 1e-6, "fromHex #RRGGBB")
	approxColor(Tingere.fromHex("ff8800"), orange, 1e-6, "fromHex rrggbb")
	approxColor(Tingere.fromHex("#F80"), orange, 1e-6, "fromHex #RGB")
	approxColor(Tingere.fromHex("f80"), orange, 1e-6, "fromHex rgb")
	approxColor(Tingere.fromHex("#000000"), Color3.new(0, 0, 0), 1e-6, "fromHex black")
	approxColor(Tingere.fromHex("000"), Color3.new(0, 0, 0), 1e-6, "fromHex short black")
	approxColor(Tingere.fromHex("#FFFFFF"), Color3.new(1, 1, 1), 1e-6, "fromHex white")
	approxColor(Tingere.fromHex("fff"), Color3.new(1, 1, 1), 1e-6, "fromHex short white")
	approxColor(Tingere.fromHex("#1a2B3c"), Color3.fromRGB(0x1a, 0x2b, 0x3c), 1e-6, "fromHex mixed case")

	assert(Tingere.toHex(orange) == "#FF8800", "toHex default includes #")
	assert(Tingere.toHex(orange, true) == "#FF8800", "toHex hash=true")
	assert(Tingere.toHex(orange, false) == "FF8800", "toHex hash=false")
	assert(Tingere.toHex(Color3.new(0, 0, 0)) == "#000000", "toHex black")
	assert(Tingere.toHex(Color3.new(1, 1, 1)) == "#FFFFFF", "toHex white")
	assert(Tingere.toHex(Color3.new(2, -0.5, 0.5)) == "#FF0080", "toHex clamps out-of-range channels")

	-- Round-trip every 8-bit grayscale and sample RGB triples
	for i = 0, 255 do
		local c = Color3.fromRGB(i, (i * 73) % 256, (i * 151) % 256)
		local hex = Tingere.toHex(c)
		local back = Tingere.fromHex(hex)
		approxColor(back, c, 1e-6, `hex round-trip {i}`)
		assert(Tingere.toHex(back) == hex, `hex canonical round-trip {i}`)
	end

	-- Invalid hex inputs
	local badInputs: { any } = {
		"",
		"#",
		"12",
		"#12",
		"1234",
		"#12345",
		"#1234567",
		"#12345678",
		"#GGGGGG",
		"##FFF",
		" #FFF",
		"#FFF ",
		"xyz",
		123456,
		nil,
	}
	for _, bad in badInputs do
		assert(Tingere.tryFromHex(bad) == nil, `tryFromHex rejects {tostring(bad)}`)
		local ok, err = pcall(Tingere.fromHex, bad)
		assert(not ok, `fromHex errors on {tostring(bad)}`)
		assert(string.find(tostring(err), "Tingere.fromHex", 1, true) ~= nil, `clear error message for {tostring(bad)}`)
	end

	local maybe = Tingere.tryFromHex("#3B82F6")
	assert(maybe ~= nil, "tryFromHex returns Color3 for valid hex")
	assert(Tingere.toHex(maybe) == "#3B82F6", "tryFromHex value matches")
end

-- 3. Linear sRGB (exact IEC 61966-2-1 transfer function)
do
	assert(Tingere.toLinear(0) == 0, "toLinear(0)")
	assert(Tingere.toLinear(1) == 1, "toLinear(1)")
	assert(Tingere.toLinear(-0.2) == 0, "toLinear negative clamps to 0")
	approx(Tingere.toLinear(0.04045), 0.04045 / 12.92, 1e-12, "toLinear threshold")
	approx(Tingere.toLinear(0.5), ((0.5 + 0.055) / 1.055) ^ 2.4, 1e-12, "toLinear(0.5)")

	assert(Tingere.fromLinear(0) == 0, "fromLinear(0)")
	approx(Tingere.fromLinear(1), 1, 1e-12, "fromLinear(1)")
	assert(Tingere.fromLinear(-0.1) == 0, "fromLinear negative clamps to 0")
	approx(Tingere.fromLinear(0.0031308), 0.0031308 * 12.92, 1e-12, "fromLinear threshold")

	-- Round-trip every 8-bit value
	for i = 0, 255 do
		local s = i / 255
		local lin = Tingere.toLinear(s)
		local back = Tingere.fromLinear(lin)
		approx(back, s, 1e-6, `linear round-trip {i}/255`)
	end

	-- colorToLinear / colorFromLinear
	local c = Color3.fromRGB(64, 128, 224)
	local lr, lg, lb = Tingere.colorToLinear(c)
	approx(lr, Tingere.toLinear(c.R), 1e-12, "colorToLinear.R")
	approx(lg, Tingere.toLinear(c.G), 1e-12, "colorToLinear.G")
	approx(lb, Tingere.toLinear(c.B), 1e-12, "colorToLinear.B")
	approxColor(Tingere.colorFromLinear(lr, lg, lb), c, 1e-6, "colorFromLinear round-trip")
	approxColor(Tingere.colorFromLinear(-1, 2, 0.5), Color3.new(0, 1, Tingere.fromLinear(0.5)), 1e-6, "colorFromLinear clamp")
end

-- 4. HSL conversions and round-trips
do
	local primaries = {
		{ color = Color3.new(1, 0, 0), h = 0, s = 1, l = 0.5, name = "red" },
		{ color = Color3.new(1, 1, 0), h = 60, s = 1, l = 0.5, name = "yellow" },
		{ color = Color3.new(0, 1, 0), h = 120, s = 1, l = 0.5, name = "green" },
		{ color = Color3.new(0, 1, 1), h = 180, s = 1, l = 0.5, name = "cyan" },
		{ color = Color3.new(0, 0, 1), h = 240, s = 1, l = 0.5, name = "blue" },
		{ color = Color3.new(1, 0, 1), h = 300, s = 1, l = 0.5, name = "magenta" },
		{ color = Color3.new(0, 0, 0), h = 0, s = 0, l = 0, name = "black" },
		{ color = Color3.new(1, 1, 1), h = 0, s = 0, l = 1, name = "white" },
		{ color = Color3.new(0.5, 0.5, 0.5), h = 0, s = 0, l = 0.5, name = "mid-gray" },
	}
	for _, p in primaries do
		local h, s, l = Tingere.toHSL(p.color)
		assert(h >= 0 and h < 360, `HSL hue range for {p.name}`)
		assert(s >= 0 and s <= 1, `HSL sat range for {p.name}`)
		assert(l >= 0 and l <= 1, `HSL light range for {p.name}`)
		approx(h, p.h, 1e-4, `toHSL {p.name} H`)
		approx(s, p.s, 1e-5, `toHSL {p.name} S`)
		approx(l, p.l, 1e-5, `toHSL {p.name} L`)
		approxColor(Tingere.fromHSL(h, s, l), p.color, 1e-5, `fromHSL {p.name}`)
	end

	-- Negative and wrapped hue angles
	approxColor(Tingere.fromHSL(-120, 1, 0.5), Color3.new(0, 0, 1), 1e-5, "fromHSL -120 -> blue")
	approxColor(Tingere.fromHSL(360, 1, 0.5), Color3.new(1, 0, 0), 1e-5, "fromHSL 360 -> red")
	approxColor(Tingere.fromHSL(480, 1, 0.5), Color3.new(0, 1, 0), 1e-5, "fromHSL 480 -> green")

	-- 9x9x9 RGB cube round-trip
	for ri = 0, 8 do
		for gi = 0, 8 do
			for bi = 0, 8 do
				local c = Color3.new(ri / 8, gi / 8, bi / 8)
				local h, s, l = Tingere.toHSL(c)
				assert(h >= 0 and h < 360, "HSL cube h in [0, 360)")
				assert(s >= 0 and s <= 1, "HSL cube s in [0, 1]")
				assert(l >= 0 and l <= 1, "HSL cube l in [0, 1]")
				approxColor(Tingere.fromHSL(h, s, l), c, 1e-5, `HSL cube ({ri},{gi},{bi})`)
			end
		end
	end
end

-- 5. OKLab & OKLCH (Bjorn Ottosson reference values, cube round-trip, gamut mapping)
do
	-- Published Bjorn Ottosson reference values
	local okRefs = {
		{ color = Color3.new(0, 0, 0), L = 0.0, a = 0.0, b = 0.0, name = "black" },
		{ color = Color3.new(1, 1, 1), L = 1.0, a = 0.0, b = 0.0, name = "white" },
		{ color = Color3.new(1, 0, 0), L = 0.627955, a = 0.224863, b = 0.125846, name = "red" },
		{ color = Color3.new(0, 1, 0), L = 0.866440, a = -0.233887, b = 0.179498, name = "green" },
		{ color = Color3.new(0, 0, 1), L = 0.452014, a = -0.032457, b = -0.311528, name = "blue" },
	}
	for _, ref in okRefs do
		local L, a, b = Tingere.toOKLab(ref.color)
		approx(L, ref.L, 1e-4, `OKLab {ref.name} L`)
		approx(a, ref.a, 1e-4, `OKLab {ref.name} a`)
		approx(b, ref.b, 1e-4, `OKLab {ref.name} b`)
		approxColor(Tingere.fromOKLab(L, a, b), ref.color, 1e-4, `fromOKLab {ref.name}`)
	end

	-- Grayscale colors must be strictly achromatic in OKLCH (C == 0, H == 0)
	for i = 0, 16 do
		local v = i / 16
		local L, C, H = Tingere.toOKLCH(Color3.new(v, v, v))
		assert(C == 0 and H == 0, `grayscale {i}/16 is achromatic`)
		approxColor(Tingere.fromOKLCH(L, C, H), Color3.new(v, v, v), 1e-4, `grayscale OKLCH round-trip {i}/16`)
	end

	-- 9x9x9 RGB cube round-trip for OKLab and OKLCH
	for ri = 0, 8 do
		for gi = 0, 8 do
			for bi = 0, 8 do
				local c = Color3.new(ri / 8, gi / 8, bi / 8)
				local L, a, b = Tingere.toOKLab(c)
				approxColor(Tingere.fromOKLab(L, a, b), c, 2e-4, `OKLab cube ({ri},{gi},{bi})`)

				local Lc, C, H = Tingere.toOKLCH(c)
				assert(H >= 0 and H < 360, "OKLCH H in [0, 360)")
				assert(C >= 0, "OKLCH C >= 0")
				approxColor(Tingere.fromOKLCH(Lc, C, H), c, 2e-4, `OKLCH cube ({ri},{gi},{bi})`)
			end
		end
	end

	-- Out-of-gamut OKLCH chroma reduction preserves L and H faithfully
	local testHues = { 20, 85, 145, 210, 265, 325 }
	for _, targetH in testHues do
		for _, targetL in { 0.35, 0.55, 0.78 } do
			local mapped = Tingere.fromOKLCH(targetL, 0.50, targetH)
			local gotL, gotC, gotH = Tingere.toOKLCH(mapped)
			assert(gotC > 0.02, `gamut-mapped ({targetL}, {targetH}) remains chromatic`)
			approx(gotL, targetL, 2e-3, `gamut-mapped L preserved ({targetL}, {targetH})`)
			assert(
				hueDiff(gotH, targetH) < 0.5,
				`gamut-mapped H preserved ({targetL}, {targetH}): got {gotH}`
			)
		end
	end

	-- Edge bounds for fromOKLCH
	approxColor(Tingere.fromOKLCH(-0.5, 0.2, 120), Color3.new(0, 0, 0), 1e-6, "fromOKLCH L<0")
	approxColor(Tingere.fromOKLCH(1.5, 0.2, 120), Color3.new(1, 1, 1), 1e-6, "fromOKLCH L>1")
end

-- 6. Perceptual operations & compositing
do
	local bg = Color3.fromRGB(20, 40, 80)
	local fg = Color3.fromRGB(220, 140, 60)
	approxColor(Tingere.over(bg, fg, 0), bg, 1e-6, "over alpha=0")
	approxColor(Tingere.over(bg, fg, 1), fg, 1e-6, "over alpha=1")
	approxColor(Tingere.over(bg, fg, -0.5), bg, 1e-6, "over alpha<0")
	approxColor(Tingere.over(bg, fg, 1.5), fg, 1e-6, "over alpha>1")
	approxColor(Tingere.over(bg, fg, 0.5), Color3.fromRGB(120, 90, 70), 1e-6, "over alpha=0.5")

	-- mixOKLab endpoints and perceptual midpoint lightness
	local red = Color3.new(1, 0, 0)
	local blue = Color3.new(0, 0, 1)
	approxColor(Tingere.mixOKLab(red, blue, 0), red, 1e-6, "mixOKLab t=0")
	approxColor(Tingere.mixOKLab(red, blue, 1), blue, 1e-6, "mixOKLab t=1")
	local Lr = Tingere.toOKLab(red)
	local Lb = Tingere.toOKLab(blue)
	local midLab = Tingere.mixOKLab(red, blue, 0.5)
	local Lmid = Tingere.toOKLab(midLab)
	approx(Lmid, (Lr + Lb) * 0.5, 2e-3, "mixOKLab midpoint lightness")

	-- mixOKLCH shortest-arc hue interpolation across 0/360 seam
	local c350 = Tingere.fromOKLCH(0.65, 0.14, 350)
	local c010 = Tingere.fromOKLCH(0.65, 0.14, 10)
	local midArc = Tingere.mixOKLCH(c350, c010, 0.5)
	local _, _, midArcH = Tingere.toOKLCH(midArc)
	assert(hueDiff(midArcH, 0) < 1.0, `mixOKLCH 350->10 shortest arc passes near 0 deg, got {midArcH}`)

	local midArcRev = Tingere.mixOKLCH(c010, c350, 0.5)
	local _, _, midArcRevH = Tingere.toOKLCH(midArcRev)
	assert(hueDiff(midArcRevH, 0) < 1.0, `mixOKLCH 10->350 shortest arc passes near 0 deg, got {midArcRevH}`)

	-- mixOKLCH achromatic-to-chromatic keeps the chromatic color's hue
	local accent = Tingere.fromOKLCH(0.60, 0.16, 250)
	local _, _, accentH = Tingere.toOKLCH(accent)
	local whiteMix = Tingere.mixOKLCH(Color3.new(1, 1, 1), accent, 0.5)
	local _, wmC, wmH = Tingere.toOKLCH(whiteMix)
	assert(wmC > 0.05, "mixOKLCH(white, accent, 0.5) stays chromatic")
	assert(hueDiff(wmH, accentH) < 1.0, `mixOKLCH(white, accent) keeps hue {accentH}, got {wmH}`)

	local blackMix = Tingere.mixOKLCH(accent, Color3.new(0, 0, 0), 0.5)
	local _, bmC, bmH = Tingere.toOKLCH(blackMix)
	assert(bmC > 0.05, "mixOKLCH(accent, black, 0.5) stays chromatic")
	assert(hueDiff(bmH, accentH) < 1.0, `mixOKLCH(accent, black) keeps hue {accentH}, got {bmH}`)

	-- mixOKLCH grayscale + grayscale stays achromatic
	local grayMix = Tingere.mixOKLCH(Color3.new(0, 0, 0), Color3.new(1, 1, 1), 0.5)
	local gmL, gmC = Tingere.toOKLCH(grayMix)
	assert(gmC == 0, "mixOKLCH(black, white) stays achromatic")
	approx(gmL, 0.5, 2e-3, "mixOKLCH(black, white, 0.5) L == 0.5")

	-- lighten / darken
	local base = Tingere.fromHex("#3B82F6")
	local baseL, baseC, baseH = Tingere.toOKLCH(base)
	local lighter = Tingere.lighten(base, 0.15)
	local darker = Tingere.darken(base, 0.15)
	local lightL, _, lightH = Tingere.toOKLCH(lighter)
	local darkL, _, darkH = Tingere.toOKLCH(darker)
	approx(lightL, baseL + 0.15, 2e-3, "lighten increases OKLCH L")
	approx(darkL, baseL - 0.15, 2e-3, "darken decreases OKLCH L")
	assert(hueDiff(lightH, baseH) < 1.0, "lighten preserves hue")
	assert(hueDiff(darkH, baseH) < 1.0, "darken preserves hue")

	-- saturate / desaturate
	local muted = Tingere.fromOKLCH(0.62, 0.06, 150)
	local moreSat = Tingere.saturate(muted, 0.08)
	local lessSat = Tingere.desaturate(muted, 0.04)
	local grayed = Tingere.desaturate(muted, 1.0)
	local _, moreC = Tingere.toOKLCH(moreSat)
	local _, lessC = Tingere.toOKLCH(lessSat)
	local grayedL, grayedC = Tingere.toOKLCH(grayed)
	assert(moreC > 0.12, `saturate increases chroma, got {moreC}`)
	assert(lessC < 0.03 and lessC > 0.01, `desaturate decreases chroma, got {lessC}`)
	assert(grayedC == 0, "desaturate by 1.0 produces achromatic gray")
	approx(grayedL, 0.62, 2e-3, "desaturate preserves lightness")

	-- The gamut has a gap near blue; more chroma must never come out as less.
	for r = 0, 255, 51 do
		for g = 0, 255, 51 do
			for b = 0, 255, 51 do
				local color = Tingere.fromHex(string.format("#%02X%02X%02X", r, g, b))
				local _, before = Tingere.toOKLCH(color)
				for _, amount in { 0.0005, 0.05, 1 } do
					local _, after = Tingere.toOKLCH(Tingere.saturate(color, amount))
					assert(after >= before - 1e-6, `saturate({r}, {g}, {b}, {amount}) took chroma from {before} to {after}`)
				end
			end
		end
	end

	-- shiftHue
	local shifted = Tingere.shiftHue(base, 120)
	local sL, _, sH = Tingere.toOKLCH(shifted)
	approx(sL, baseL, 2e-3, "shiftHue preserves L")
	assert(hueDiff(sH, (baseH + 120) % 360) < 1.0, "shiftHue rotates H by +120")

	local shiftedNeg = Tingere.shiftHue(base, -400)
	local _, _, snH = Tingere.toOKLCH(shiftedNeg)
	assert(hueDiff(snH, (baseH - 400) % 360) < 1.0, "shiftHue rotates H by -400")

	local gray = Color3.new(0.4, 0.4, 0.4)
	approxColor(Tingere.shiftHue(gray, 90), gray, 1e-6, "shiftHue on gray is unchanged")
	assert(baseC > 0, "base is chromatic")
end

finished()
print("conversions spec passed")
