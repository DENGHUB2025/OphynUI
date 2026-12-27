local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Config = {}
Config.__index = Config

local function hasFS()
	return type(readfile) == "function"
		and type(writefile) == "function"
		and type(isfile) == "function"
		and type(isfolder) == "function"
		and type(makefolder) == "function"
end

function Config.new(folderName)
	local lp = Players.LocalPlayer
	local rawName = (lp and lp.Name) or "Guest"
	local username = rawName:gsub("[^%w_%-]", "_")
	local base = tostring(folderName or "OphynUI")
	local dir = base .. "/configs"
	local path = dir .. "/" .. username .. ".json"

	local self = setmetatable({
		folder = base,
		dir = dir,
		path = path,
		data = {},
		enabled = hasFS(),
	}, Config)

	self:Load()
	return self
end

function Config:Load()
	if not self.enabled then
		return self.data
	end
	local ok, raw = pcall(function()
		if isfile(self.path) then
			return readfile(self.path)
		end
		return nil
	end)
	if ok and type(raw) == "string" and raw ~= "" then
		local decOk, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if decOk and type(decoded) == "table" then
			self.data = decoded
		end
	end
	return self.data
end

function Config:Save()
	if not self.enabled then
		return false
	end
	local ok = pcall(function()
		if not isfolder(self.folder) then
			makefolder(self.folder)
		end
		if not isfolder(self.dir) then
			makefolder(self.dir)
		end
		writefile(self.path, HttpService:JSONEncode(self.data))
	end)
	return ok
end

function Config:Get(key, default)
	if key == nil then
		return default
	end
	local v = self.data[tostring(key)]
	if v == nil then
		return default
	end
	return v
end

function Config:Set(key, value)
	if key == nil then
		return
	end
	self.data[tostring(key)] = value
	self:Save()
end

return Config
