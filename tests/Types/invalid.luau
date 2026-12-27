--!strict
-- Each marked line must be reported by the type checker.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tingere = require(ReplicatedStorage.Tingere)

local c = Color3.new(0.2, 0.4, 0.8)

local function wrong()
	local badFromHex: Color3 = Tingere.fromHex(123) -- error: fromHex requires string
	local badTry: Color3 = Tingere.tryFromHex("#fff") -- error: tryFromHex returns Color3?, not Color3
	local badToHex: number = Tingere.toHex(c) -- error: toHex returns string
	local badToHexArg: string = Tingere.toHex("not-color") -- error: toHex requires Color3
	local badLinear: number = Tingere.toLinear("0.5") -- error: toLinear requires number
	local badHsl: Color3 = Tingere.fromHSL("210", 0.5, 0.5) -- error: fromHSL h must be number
	local badOkLab: Color3 = Tingere.fromOKLab(0.5, 0.1) -- error: fromOKLab requires 3 numbers
	local badMix: Color3 = Tingere.mixOKLCH(c, c, "0.5") -- error: mixOKLCH t must be number
	local badOver: Color3 = Tingere.over(c, "fg", 0.5) -- error: over foreground must be Color3
	local badLum: string = Tingere.luminance(c) -- error: luminance returns number
	local badAA: number = Tingere.meetsAA(c, c) -- error: meetsAA returns boolean
	local badAAA: boolean = Tingere.meetsAAA(c, c, "yes") -- error: largeText must be boolean?
	local badInk: Color3 = Tingere.pickInk(c, "#000") -- error: darkInk must be Color3?
	local badEnsure: Color3 = Tingere.ensureContrast(c, c, "4.5") -- error: minRatio must be number?
	local r = Tingere.ramp(c)
	local badStop: Color3 = r.Dark4 -- error: Dark4 does not exist on Ramp
	local badOpts: Tingere.RampOptions = { lightnessStep = "0.1" } -- error: lightnessStep must be number?
	Tingere.nonExistent() -- error: unknown method
	print(
		badFromHex,
		badTry,
		badToHex,
		badToHexArg,
		badLinear,
		badHsl,
		badOkLab,
		badMix,
		badOver,
		badLum,
		badAA,
		badAAA,
		badInk,
		badEnsure,
		badStop,
		badOpts
	)
end

return wrong
