--!strict
-- WCAG 2.1 accessibility, contrast solving, and accessible OKLCH palette ramps.

local Loader = require("../Harness/Loader")
local Gate = require("../Harness/Gate")
local finished = Gate.watchdog()
local roblox = require("@lune/roblox")

local Color3 = roblox.Color3
local Tingere = Loader.new():require("src/init.luau")

local function approx(a: number, b: number, eps: number, label: string)
	assert(math.abs(a - b) <= eps, `{label}: expected {b} (+/- {eps}), got {a} (diff {math.abs(a - b)})`)
end

local function hueDiff(h1: number, h2: number): number
	local d = math.abs(h1 - h2) % 360
	return if d > 180 then 360 - d else d
end

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

-- 1. Exact WCAG 2.1 relative luminance and contrast ratio reference values
do
	assert(Tingere.luminance(BLACK) == 0, "luminance(black) == 0")
	approx(Tingere.luminance(WHITE), 1, 1e-12, "luminance(white) == 1")
	approx(Tingere.luminance(Color3.new(1, 0, 0)), 0.2126, 1e-12, "luminance(red)")
	approx(Tingere.luminance(Color3.new(0, 1, 0)), 0.7152, 1e-12, "luminance(green)")
	approx(Tingere.luminance(Color3.new(0, 0, 1)), 0.0722, 1e-12, "luminance(blue)")

	approx(Tingere.contrastRatio(BLACK, WHITE), 21.0, 1e-12, "contrastRatio(black, white) == 21")
	approx(Tingere.contrastRatio(WHITE, BLACK), 21.0, 1e-12, "contrastRatio(white, black) == 21")
	approx(Tingere.contrastRatio(BLACK, BLACK), 1.0, 1e-12, "contrastRatio(black, black) == 1")
	approx(Tingere.contrastRatio(WHITE, WHITE), 1.0, 1e-12, "contrastRatio(white, white) == 1")

	-- Symmetry & known W3C boundary pair (#767676 vs #777777 on white)
	local gray76 = Tingere.fromHex("#767676")
	local gray77 = Tingere.fromHex("#777777")
	local r76 = Tingere.contrastRatio(gray76, WHITE)
	local r77 = Tingere.contrastRatio(gray77, WHITE)
	approx(r76, Tingere.contrastRatio(WHITE, gray76), 1e-12, "contrastRatio symmetry")
	assert(r76 > 4.5 and r76 < 4.6, `#767676 on white ~4.54:1, got {r76}`)
	assert(r77 > 4.4 and r77 < 4.5, `#777777 on white ~4.48:1, got {r77}`)

	-- meetsAA / meetsAAA
	assert(Tingere.meetsAA(gray76, WHITE), "#767676 on white meets AA")
	assert(not Tingere.meetsAA(gray77, WHITE), "#777777 on white fails AA normal")
	assert(Tingere.meetsAA(gray77, WHITE, true), "#777777 on white passes AA large")
	assert(not Tingere.meetsAAA(gray76, WHITE), "#767676 on white fails AAA normal")
	assert(Tingere.meetsAAA(gray76, WHITE, true), "#767676 on white passes AAA large")
	assert(Tingere.meetsAAA(BLACK, WHITE), "black on white passes AAA")
end

-- 2. pickInk
do
	assert(Tingere.pickInk(BLACK) == WHITE, "pickInk on black -> white")
	assert(Tingere.pickInk(WHITE) == BLACK, "pickInk on white -> black")
	assert(Tingere.pickInk(Tingere.fromHex("#18181B")) == WHITE, "pickInk on dark surface -> white")
	assert(Tingere.pickInk(Tingere.fromHex("#F8FAFC")) == BLACK, "pickInk on light surface -> black")

	local customDark = Tingere.fromHex("#111827")
	local customLight = Tingere.fromHex("#F9FAFB")
	assert(Tingere.pickInk(Tingere.fromHex("#0F172A"), customDark, customLight) == customLight, "custom light ink")
	assert(Tingere.pickInk(Tingere.fromHex("#E2E8F0"), customDark, customLight) == customDark, "custom dark ink")
end

-- 3. ensureContrast across full 9x9x9 RGB cube (729 colors) against dark, light, and mid surfaces
do
	local surfaces = {
		{ name = "pure-black", color = BLACK },
		{ name = "dark-ui", color = Tingere.fromHex("#14161D") },
		{ name = "mid-gray", color = Tingere.fromHex("#767676") },
		{ name = "light-ui", color = Tingere.fromHex("#F4F6FA") },
		{ name = "pure-white", color = WHITE },
	}

	local checked = 0
	for _, surface in surfaces do
		for ri = 0, 8 do
			for gi = 0, 8 do
				for bi = 0, 8 do
					local fg = Color3.new(ri / 8, gi / 8, bi / 8)
					local solved = Tingere.ensureContrast(fg, surface.color)
					local ratio = Tingere.contrastRatio(solved, surface.color)
					assert(
						ratio >= 4.5,
						`ensureContrast failed on {surface.name} for ({ri}/8,{gi}/8,{bi}/8): ratio={ratio}`
					)
					checked += 1
				end
			end
		end
	end
	assert(checked == 9 * 9 * 9 * #surfaces, "checked every cube color against every surface")

	-- Fast path: already-compliant foreground is returned unchanged
	local alreadyGood = Tingere.fromHex("#93C5FD")
	local darkBg = Tingere.fromHex("#0F172A")
	assert(Tingere.contrastRatio(alreadyGood, darkBg) >= 4.5, "precondition: alreadyGood passes AA")
	assert(Tingere.ensureContrast(alreadyGood, darkBg) == alreadyGood, "already compliant returns fg untouched")

	-- Hue preservation when contrast-adjusting a chromatic accent
	local brightYellow = Tingere.fromHex("#FACC15")
	local _, _, yellowH = Tingere.toOKLCH(brightYellow)
	local solvedYellow = Tingere.ensureContrast(brightYellow, WHITE, 4.5)
	local _, syC, syH = Tingere.toOKLCH(solvedYellow)
	assert(Tingere.contrastRatio(solvedYellow, WHITE) >= 4.5, "solved yellow meets AA on white")
	assert(syC > 0.05, "solved yellow remains chromatic")
	assert(hueDiff(syH, yellowH) < 1.0, `solved yellow preserves hue ({yellowH} vs {syH})`)

	-- AAA target on dark surface
	local blue = Tingere.fromHex("#2563EB")
	local solvedAAA = Tingere.ensureContrast(blue, darkBg, 7.0)
	assert(Tingere.contrastRatio(solvedAAA, darkBg) >= 7.0, "ensureContrast hits AAA 7.0 on dark surface")

	-- Impossible target on mid-gray falls back to pickInk
	local midGray = Tingere.fromHex("#808080")
	local impossible = Tingere.ensureContrast(Tingere.fromHex("#3B82F6"), midGray, 10.0)
	assert(impossible == Tingere.pickInk(midGray), "impossible contrast ratio falls back to pickInk")
end

-- 4. Accessible OKLCH palette ramps
do
	local accents = {
		{ name = "blue", hex = "#3B82F6" },
		{ name = "red", hex = "#EF4444" },
		{ name = "emerald", hex = "#10B981" },
		{ name = "amber", hex = "#F59E0B" },
		{ name = "violet", hex = "#8B5CF6" },
		{ name = "rose", hex = "#F43F5E" },
		{ name = "slate", hex = "#64748B" },
		{ name = "very-dark", hex = "#111827" },
		{ name = "very-light", hex = "#FEF08A" },
	}

	local stopOrder = { "Dark3", "Dark2", "Dark1", "Base", "Light1", "Light2", "Light3" }

	for _, entry in accents do
		local accent = Tingere.fromHex(entry.hex)
		local r = Tingere.ramp(accent)
		assert(table.isfrozen(r), `ramp({entry.name}) is frozen`)
		assert(r.Base == accent, `ramp({entry.name}).Base == accent`)

		local prevL = -1
		for _, key in stopOrder do
			local stop = (r :: any)[key]
			assert(stop ~= nil, `ramp({entry.name}) has stop {key}`)
			local L = Tingere.toOKLab(stop)
			assert(L > prevL, `ramp({entry.name}) strictly monotonic at {key}: {L} <= {prevL}`)
			prevL = L
		end
	end

	-- Extreme pure black & pure white ramps stay non-decreasing and valid
	for _, extreme in { BLACK, WHITE } do
		local r = Tingere.ramp(extreme)
		assert(table.isfrozen(r), "extreme ramp is frozen")
		assert(r.Base == extreme, "extreme ramp Base == input")
		local prevL = -1
		for _, key in stopOrder do
			local L = Tingere.toOKLab((r :: any)[key])
			assert(L >= prevL - 1e-5, `extreme ramp non-decreasing at {key}`)
			prevL = L
		end
	end

	-- Custom RampOptions
	local accent = Tingere.fromHex("#6366F1")
	local wide = Tingere.ramp(accent, {
		darkStep = 0.14,
		lightStep = 0.12,
		darkChromaScale = 0.85,
		lightChromaScale = 0.80,
		minLightness = 0.08,
		maxLightness = 0.95,
	})
	local narrow = Tingere.ramp(accent, {
		lightnessStep = 0.04,
		chromaScale = 1.0,
	})
	local wideDark3L = Tingere.toOKLab(wide.Dark3)
	local narrowDark3L = Tingere.toOKLab(narrow.Dark3)
	local wideLight3L = Tingere.toOKLab(wide.Light3)
	local narrowLight3L = Tingere.toOKLab(narrow.Light3)
	assert(wideDark3L < narrowDark3L, "larger darkStep produces darker Dark3")
	assert(wideLight3L > narrowLight3L, "larger lightStep produces lighter Light3")
end

-- Fixed seed keeps every failing pair reproducible without changing math.random.
do
	local seed = 713
	local function channel()
		seed = seed * 16807 % 2147483647
		return seed / 2147483647
	end
	for i = 1, 1000 do
		local fg = Color3.new(channel(), channel(), channel())
		local bg = Color3.new(channel(), channel(), channel())
		for _, color in {
			Tingere.fromOKLab(Tingere.toOKLab(fg)),
			Tingere.fromOKLCH(Tingere.toOKLCH(fg)),
			Tingere.fromHSL(Tingere.toHSL(fg)),
		} do
			approx(color.R, fg.R, 1e-5, `red {i}`)
			approx(color.G, fg.G, 1e-5, `green {i}`)
			approx(color.B, fg.B, 1e-5, `blue {i}`)
		end
		local best = math.max(Tingere.contrastRatio(BLACK, bg), Tingere.contrastRatio(WHITE, bg))
		for _, ratio in { 3, 4.5, 7, 21 } do
			local solved = Tingere.ensureContrast(fg, bg, ratio)
			assert(Tingere.contrastRatio(solved, bg) >= math.min(ratio, best), `contrast {i} at {ratio}`)
			if Tingere.contrastRatio(fg, bg) >= ratio then assert(solved == fg) end
		end
	end
end

finished()
print("contrast_and_ramps spec passed")
