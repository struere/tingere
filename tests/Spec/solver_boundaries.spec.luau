
--!strict
local Loader = require("../Harness/Loader")
local roblox = require("@lune/roblox")
local Tingere = Loader.new():require("src/init.luau")

local function gray(luminance: number)
	return Tingere.colorFromLinear(luminance, luminance, luminance)
end

-- Both solutions are feasible. The nearest side changes with the foreground.
local background = gray(0.18)
local dark = Tingere.ensureContrast(gray(0.10), background, 2)
local light = Tingere.ensureContrast(gray(0.36), background, 2)
assert(Tingere.luminance(dark) < 0.18 and Tingere.contrastRatio(dark, background) >= 2)
assert(Tingere.luminance(light) > 0.18 and Tingere.contrastRatio(light, background) >= 2)

local white, black = gray(1), gray(0)
assert(Tingere.ensureContrast(gray(0.25), white, math.huge) == black)
assert(Tingere.ensureContrast(gray(0.25), black, math.huge) == white)
-- These exact feasible targets need the corresponding endpoint.
assert(Tingere.ensureContrast(gray(0.25), white, 21) == black)
assert(Tingere.ensureContrast(gray(0.25), black, 21) == white)

-- One-sided overrides must leave the other side of the palette alone.
local accent = Tingere.fromOKLCH(0.6, 0.05, 225)
local default = Tingere.ramp(accent, { chromaScale = 1 })
local muted = Tingere.ramp(accent, { chromaScale = 1, darkChromaScale = 0.5 })
local _, darkChroma = Tingere.toOKLCH(muted.Dark1)
local _, defaultChroma = Tingere.toOKLCH(default.Dark1)
assert(math.abs(darkChroma / defaultChroma - 0.5) < 1e-5)
assert(muted.Light1 == default.Light1 and muted.Light2 == default.Light2 and muted.Light3 == default.Light3)

-- NaN in clamped RGB inputs maps to zero; infinities clamp to the endpoints.
local unusual = roblox.Color3.new(0 / 0, math.huge, -math.huge)
assert(Tingere.toHex(unusual) == "#00FF00")
local L, C, H = Tingere.toOKLCH(unusual)
local l, c, h = Tingere.toOKLCH(roblox.Color3.new(0, 1, 0))
assert(L == l and C == c and H == h)
print("solver boundary spec passed")
