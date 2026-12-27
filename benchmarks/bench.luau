--!strict
-- Microbenchmarks for Tingere color science, perceptual mixing, WCAG 2.1
-- contrast solving, and OKLCH palette ramp generation.
--
-- Usage:
--   lune run benchmarks/bench.luau
--   powershell -NoProfile -ExecutionPolicy Bypass -File benchmarks/pinned.ps1 lune run benchmarks/bench.luau --rounds 11

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local mode = "interpreted"
local rounds = 7
local warmup = 2

do
	local args = process.args
	local i = 1
	while i <= #args do
		local a = args[i]
		if a == "--mode" then
			i += 1
			mode = args[i]
		elseif a == "--rounds" then
			i += 1
			rounds = assert(tonumber(args[i]), "bad --rounds")
		elseif a == "--warmup" then
			i += 1
			warmup = assert(tonumber(args[i]), "bad --warmup")
		else
			error(`unknown arg: {a}`)
		end
		i += 1
	end
end

local isNative = mode == "native"
assert(mode == "interpreted" or mode == "native", `--mode must be interpreted or native, got {mode}`)

local function loadTingere(native: boolean): any
	local source = fs.readFile("src/init.luau")
	local body = string.gsub(source, "^%s*(%-%-![^\n]*\n)+", "")
	local header = if native then "--!native\n--!optimize 2\n" else "--!optimize 2\n"
	local env: { [string]: any } = {}
	for k, v in roblox :: any do
		env[k] = v
	end
	local chunk = luau.load(header .. body, {
		debugName = "src/init.luau",
		codegenEnabled = native,
		environment = env,
	})
	return (chunk :: any)()
end

local Color3 = roblox.Color3
local Tingere = loadTingere(isNative)

-- Deterministic palette of 64 representative sRGB colors
local PALETTE_N = 64
local palette = table.create(PALETTE_N)
local hexPalette = table.create(PALETTE_N)
for i = 1, PALETTE_N do
	local r = ((i * 37) % 256) / 255
	local g = ((i * 91 + 53) % 256) / 255
	local b = ((i * 149 + 117) % 256) / 255
	local c = Color3.new(r, g, b)
	palette[i] = c
	hexPalette[i] = Tingere.toHex(c)
end

local DARK_BG = Tingere.fromHex("#14161D")
local LIGHT_BG = Tingere.fromHex("#F4F6FA")
local WHITE = Color3.new(1, 1, 1)

local sink = 0

type Case = {
	name: string,
	ops: number,
	run: () -> (),
}

local cases: { Case } = {
	{
		name = "fromHex",
		ops = 100000,
		run = function()
			local acc = 0
			for i = 1, 100000 do
				local c = Tingere.fromHex(hexPalette[(i % PALETTE_N) + 1])
				acc += c.R
			end
			sink += acc
		end,
	},
	{
		name = "toHex",
		ops = 100000,
		run = function()
			local acc = 0
			for i = 1, 100000 do
				local h = Tingere.toHex(palette[(i % PALETTE_N) + 1])
				acc += #h
			end
			sink += acc
		end,
	},
	{
		name = "toOKLab + fromOKLab",
		ops = 50000,
		run = function()
			local acc = 0
			for i = 1, 50000 do
				local L, a, b = Tingere.toOKLab(palette[(i % PALETTE_N) + 1])
				local c = Tingere.fromOKLab(L, a, b)
				acc += c.G
			end
			sink += acc
		end,
	},
	{
		name = "toOKLCH + fromOKLCH (in-gamut)",
		ops = 50000,
		run = function()
			local acc = 0
			for i = 1, 50000 do
				local L, C, H = Tingere.toOKLCH(palette[(i % PALETTE_N) + 1])
				local c = Tingere.fromOKLCH(L, C, H)
				acc += c.B
			end
			sink += acc
		end,
	},
	{
		name = "fromOKLCH (out-of-gamut clip)",
		ops = 20000,
		run = function()
			local acc = 0
			for i = 1, 20000 do
				local c = Tingere.fromOKLCH(0.65, 0.35, (i * 13) % 360)
				acc += c.R
			end
			sink += acc
		end,
	},
	{
		name = "mixOKLab",
		ops = 50000,
		run = function()
			local acc = 0
			for i = 1, 50000 do
				local a = palette[(i % PALETTE_N) + 1]
				local b = palette[((i + 17) % PALETTE_N) + 1]
				local c = Tingere.mixOKLab(a, b, 0.5)
				acc += c.R
			end
			sink += acc
		end,
	},
	{
		name = "mixOKLCH",
		ops = 50000,
		run = function()
			local acc = 0
			for i = 1, 50000 do
				local a = palette[(i % PALETTE_N) + 1]
				local b = palette[((i + 17) % PALETTE_N) + 1]
				local c = Tingere.mixOKLCH(a, b, 0.5)
				acc += c.R
			end
			sink += acc
		end,
	},
	{
		name = "luminance + contrastRatio",
		ops = 100000,
		run = function()
			local acc = 0
			for i = 1, 100000 do
				acc += Tingere.contrastRatio(palette[(i % PALETTE_N) + 1], DARK_BG)
			end
			sink += acc
		end,
	},
	{
		name = "ensureContrast (fast path)",
		ops = 100000,
		run = function()
			local acc = 0
			for _ = 1, 100000 do
				local c = Tingere.ensureContrast(WHITE, DARK_BG, 4.5)
				acc += c.R
			end
			sink += acc
		end,
	},
	{
		name = "ensureContrast (solve)",
		ops = 10000,
		run = function()
			local acc = 0
			for i = 1, 10000 do
				local bg = if i % 2 == 0 then DARK_BG else LIGHT_BG
				local c = Tingere.ensureContrast(palette[(i % PALETTE_N) + 1], bg, 4.5)
				acc += c.G
			end
			sink += acc
		end,
	},
	{
		name = "ramp (7-stop OKLCH)",
		ops = 10000,
		run = function()
			local acc = 0
			for i = 1, 10000 do
				local r = Tingere.ramp(palette[(i % PALETTE_N) + 1])
				acc += r.Dark3.R + r.Light3.B
			end
			sink += acc
		end,
	},
}

local function median(samples: { number }): number
	table.sort(samples)
	local n = #samples
	if n % 2 == 1 then
		return samples[(n + 1) // 2]
	end
	return (samples[n // 2] + samples[n // 2 + 1]) * 0.5
end

print(`Tingere v{Tingere.VERSION} benchmarks (mode={mode}, warmup={warmup}, rounds={rounds})`)
print(string.format("%-32s %10s %12s %14s", "Workload", "Median ms", "ns / op", "ops / sec"))
print(string.rep("-", 72))

for _, c in cases do
	for _ = 1, warmup do
		c.run()
	end
	local samples = table.create(rounds)
	for r = 1, rounds do
		local t0 = os.clock()
		c.run()
		samples[r] = (os.clock() - t0) * 1000
	end
	local medMs = median(samples)
	local nsPerOp = (medMs * 1e6) / c.ops
	local opsPerSec = c.ops / (medMs * 1e-3)
	print(string.format("%-32s %10.2f %12.1f %14.0f", c.name, medMs, nsPerOp, opsPerSec))
end

assert(sink == sink, "keep sink live")
