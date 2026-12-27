--!strict
-- Must type-check with no errors.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tingere = require(ReplicatedStorage.Tingere)

local mod: Tingere.Tingere = Tingere
local version: string = mod.VERSION

local rgb: Tingere.RGB = { r = 0.2, g = 0.4, b = 0.8 }
local hsl: Tingere.HSL = { h = 210, s = 0.7, l = 0.5 }
local lab: Tingere.OKLab = { L = 0.6, a = -0.05, b = -0.12 }
local lch: Tingere.OKLCH = { L = 0.6, C = 0.13, H = 247 }
print(version, rgb, hsl, lab, lch)

-- Hex & channel codecs
local c1: Color3 = Tingere.fromHex("#3B82F6")
local maybe: Color3? = Tingere.tryFromHex("fff")
local hex1: string = Tingere.toHex(c1)
local hex2: string = Tingere.toHex(c1, false)
print(maybe, hex1, hex2)

-- Linear sRGB
local lin: number = Tingere.toLinear(0.5)
local srgb: number = Tingere.fromLinear(lin)
local lr: number, lg: number, lb: number = Tingere.colorToLinear(c1)
local cLin: Color3 = Tingere.colorFromLinear(lr, lg, lb)
print(srgb, cLin)

-- HSL
local h: number, s: number, l: number = Tingere.toHSL(c1)
local cHsl: Color3 = Tingere.fromHSL(h, s, l)
print(cHsl)

-- OKLab & OKLCH
local L: number, a: number, b: number = Tingere.toOKLab(c1)
local cLab: Color3 = Tingere.fromOKLab(L, a, b)
local Lc: number, C: number, H: number = Tingere.toOKLCH(c1)
local cLch: Color3 = Tingere.fromOKLCH(Lc, C, H)
print(cLab, cLch)

-- Perceptual operations & compositing
local bg = Color3.fromRGB(20, 22, 30)
local comp: Color3 = Tingere.over(bg, c1, 0.5)
local mLab: Color3 = Tingere.mixOKLab(bg, c1, 0.5)
local mLch: Color3 = Tingere.mixOKLCH(bg, c1, 0.5)
local lighter: Color3 = Tingere.lighten(c1, 0.1)
local darker: Color3 = Tingere.darken(c1, 0.1)
local moreSat: Color3 = Tingere.saturate(c1, 0.05)
local lessSat: Color3 = Tingere.desaturate(c1, 0.05)
local shifted: Color3 = Tingere.shiftHue(c1, 45)
print(comp, mLab, mLch, lighter, darker, moreSat, lessSat, shifted)

-- WCAG 2.1 accessibility
local lum: number = Tingere.luminance(c1)
local ratio: number = Tingere.contrastRatio(c1, bg)
local aa1: boolean = Tingere.meetsAA(c1, bg)
local aa2: boolean = Tingere.meetsAA(c1, bg, true)
local aaa1: boolean = Tingere.meetsAAA(c1, bg)
local aaa2: boolean = Tingere.meetsAAA(c1, bg, false)
local ink1: Color3 = Tingere.pickInk(bg)
local ink2: Color3 = Tingere.pickInk(bg, Color3.new(0, 0, 0), Color3.new(1, 1, 1))
local safe1: Color3 = Tingere.ensureContrast(c1, bg)
local safe2: Color3 = Tingere.ensureContrast(c1, bg, 7.0)
print(lum, ratio, aa1, aa2, aaa1, aaa2, ink1, ink2, safe1, safe2)

-- Accessible palette ramps
local opts: Tingere.RampOptions = {
	lightnessStep = 0.1,
	chromaScale = 0.9,
	minLightness = 0.06,
	maxLightness = 0.96,
}
local r1: Tingere.Ramp = Tingere.ramp(c1)
local r2: Tingere.Ramp = Tingere.ramp(c1, opts)
local stops: { Color3 } = { r1.Dark3, r1.Dark2, r1.Dark1, r1.Base, r1.Light1, r1.Light2, r1.Light3 }
print(r2.Base, stops)

return r1
