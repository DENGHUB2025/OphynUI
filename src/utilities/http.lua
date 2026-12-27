local Http = {}

function Http.loadRemote(url, retries)
	local attempts = math.max(1, (tonumber(retries) or 0) + 1)
	local lastErr

	for i = 1, attempts do
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)

		if ok and type(body) == "string" and body ~= "" then
			local fn, compileErr = loadstring(body)
			if type(fn) == "function" then
				local runOk, result = pcall(fn)
				if runOk then
					return result, nil
				end
				lastErr = result
			else
				lastErr = compileErr
			end
		else
			lastErr = ok and "empty response" or body
		end

		if i < attempts then
			task.wait(0.25)
		end
	end

	return nil, tostring(lastErr or "failed to load remote module")
end

return Http
