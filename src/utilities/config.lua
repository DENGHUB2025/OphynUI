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

local function sanitizeName(name)
	local s = tostring(name or "default"):gsub("[^%w_%-]", "_")
	return s ~= "" and s or "default"
end

function Config.new(folderName, folderGame)
	local lp = Players.LocalPlayer
	local rawName = (lp and lp.Name) or "Guest"
	local username = sanitizeName(rawName)
	local base = tostring(folderName or "OphynUI")
	local sub = ""
	if folderGame ~= nil then
		sub = tostring(folderGame):gsub("^%s+", ""):gsub("%s+$", ""):gsub("[\\/:*?\"<>|]", "_")
	end
	local gameFolder = sub ~= "" and (base .. "/" .. sub) or nil
	local dir = (gameFolder or base) .. "/configs"
	local path = dir .. "/" .. username .. ".json"

	local self = setmetatable({
		folder = base,
		gameFolder = gameFolder,
		dir = dir,
		profile = username,
		path = path,
		data = {},
		enabled = hasFS(),
		_savePending = false,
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

function Config:Save(immediate)
	if not self.enabled then
		return false
	end
	if immediate then
		self._savePending = false
		local ok = pcall(function()
			if not isfolder(self.folder) then
				makefolder(self.folder)
			end
			if self.gameFolder and not isfolder(self.gameFolder) then
				makefolder(self.gameFolder)
			end
			if not isfolder(self.dir) then
				makefolder(self.dir)
			end
			writefile(self.path, HttpService:JSONEncode(self.data))
		end)
		return ok
	end
	if self._savePending then
		return true
	end
	self._savePending = true
	task.delay(0.25, function()
		if self._savePending then
			self:Save(true)
		end
	end)
	return true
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

function Config:Set(key, value, immediate)
	if key == nil then
		return
	end
	self.data[tostring(key)] = value
	self:Save(immediate)
end

function Config:Delete(key)
	if key == nil then
		return
	end
	self.data[tostring(key)] = nil
	self:Save(true)
end

function Config:Reset()
	self.data = {}
	return self:Save(true)
end

function Config:List()
	local out = {}
	if not self.enabled or type(listfiles) ~= "function" then
		return out
	end
	pcall(function()
		if not isfolder(self.dir) then return end
		for _, full in ipairs(listfiles(self.dir)) do
			local name = tostring(full):match("([^/\\]+)%.json$")
			if name then
				table.insert(out, name)
			end
		end
	end)
	table.sort(out)
	return out
end

function Config:SaveProfile(name)
	local pName = sanitizeName(name or self.profile)
	self.profile = pName
	self.path = self.dir .. "/" .. pName .. ".json"
	return self:Save(true)
end

function Config:LoadProfile(name)
	local pName = sanitizeName(name or self.profile)
	self.profile = pName
	self.path = self.dir .. "/" .. pName .. ".json"
	self.data = {}
	return self:Load()
end

function Config:DeleteProfile(name)
	if not self.enabled or type(delfile) ~= "function" then
		return false
	end
	local pName = sanitizeName(name)
	local target = self.dir .. "/" .. pName .. ".json"
	local ok = pcall(function()
		if isfile(target) then
			delfile(target)
		end
	end)
	return ok
end

return Config
