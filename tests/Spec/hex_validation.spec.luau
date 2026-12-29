--!strict
local Loader = require("../Harness/Loader")
local Tingere = Loader.new():require("src/init.luau")

local function reject(input: any)
	assert(Tingere.tryFromHex(input) == nil, "tryFromHex must reject invalid input")
	local caller: number? = nil
	local ok, err = pcall(function()
		caller = debug.info(1, "l") + 1
		Tingere.fromHex(input)
	end)
	local line, detail = string.match(tostring(err), "hex_validation%.spec:(%d+): (.*)$")
	local expected = `Tingere.fromHex: invalid hex color "{tostring(input)}" (expected #RRGGBB, RRGGBB, #RGB, or RGB)`
	assert(not ok and tonumber(line) == caller and detail == expected, `expected caller line {caller} with {expected}, got {err}`)
end

reject(nil)
reject(false)
reject(123)
reject("#")
reject("##FF00FF")
reject("0x1234")
reject("aBcDEx")
reject("#aBz")
reject("#a\0B")

-- Every byte in every digit position, with and without the hash prefix.
local valid = "09AfBe"
for _, digits in { string.sub(valid, 1, 3), valid } do
	for _, prefix in { "", "#" } do
		for index = 1, #digits do
			for byte = 0, 255 do
				local input = prefix .. string.sub(digits, 1, index - 1) .. string.char(byte) .. string.sub(digits, index + 1)
				local expected = (byte >= 48 and byte <= 57) or (byte >= 65 and byte <= 70) or (byte >= 97 and byte <= 102)
				assert((Tingere.tryFromHex(input) ~= nil) == expected, `unexpected parse for byte {byte} at digit {index}`)
			end
		end
	end
end

print("hex validation spec passed")
