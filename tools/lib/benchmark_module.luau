--!strict
-- Lune disables native compilation when luau.load receives an environment.
-- Pass the library's Roblox constructors as locals in both benchmark modes.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local function loadModule(path: string, native: boolean): any
	local source = fs.readFile(path)
	local header = string.match(source, "^%-%-![^\n]*\n")
	assert(header == "--!native\n" or header == "--!native\r\n", `Tingere: expected --!native at the start of {path}`)
	local start = #header + 1
	while string.sub(source, start, start + 2) == "--!" do
		start = (string.find(source, "\n", start, true) or #source) + 1
	end
	local directives = string.sub(source, if native then 1 else #header + 1, start - 1)
	local wrapped = directives .. "return function(Color3) " .. string.sub(source, start) .. "\nend"
	local factory = luau.load(wrapped, { debugName = path, codegenEnabled = native })()
	return factory(roblox.Color3)
end

return loadModule
