
--!strict
-- A kernel can outgrow the compiler's limits and silently run in the VM.
local loadModule = require("./benchmark_module")
local NAME = "OKLCH gamut mapping"
local MINIMUM_SPEEDUP = 1.75

local function workload(library: any): () -> number
	local hues = table.create(256)
	for i = 1, 256 do
		hues[i] = i * 149 % 360
	end
	local fromOKLCH: (number, number, number) -> any = library.fromOKLCH
	return function()
		local total = 0
		for i = 1, 16384 do
			local color = fromOKLCH(0.35 + i % 19 * 0.025, 0.25 + i % 11 * 0.06, hues[(i - 1) % 256 + 1])
			total += color.R + color.G * 2 + color.B * 3
		end
		return total
	end
end

local Native = {}

function Native.check(path: string): string
	local interpreted = workload(loadModule(path, false))
	local native = workload(loadModule(path, true))
	local expected = string.pack("<d", interpreted())
	assert(string.pack("<d", native()) == expected, `{NAME}: native and interpreted results differ in {path}`)

	local interpretedTimes, nativeTimes = {}, {}
	for round = 1, 7 do
		local start = os.clock()
		if round % 2 == 1 then
			interpreted()
			interpretedTimes[round] = os.clock() - start
			start = os.clock()
			native()
			nativeTimes[round] = os.clock() - start
		else
			native()
			nativeTimes[round] = os.clock() - start
			start = os.clock()
			interpreted()
			interpretedTimes[round] = os.clock() - start
		end
	end
	table.sort(interpretedTimes)
	table.sort(nativeTimes)
	local speedup = interpretedTimes[4] / nativeTimes[4]
	assert(speedup >= MINIMUM_SPEEDUP, string.format("%s is only %.2fx faster as native code in %s", NAME, speedup, path))
	return string.format("%s is %.2fx faster as native code in %s", NAME, speedup, path)
end

return Native
