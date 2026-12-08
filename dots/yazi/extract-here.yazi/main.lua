--- @since 26.8.15

local selected_or_hovered = ya.sync(function()
	local tab, paths = cx.active, {}
	for _, url in pairs(tab.selected) do
		paths[#paths + 1] = tostring(url)
	end
	if #paths == 0 and tab.current.hovered then
		paths[1] = tostring(tab.current.hovered.url)
	end
	return paths
end)

local function split(path)
	return path:match("^(.*)/([^/]+)$")
end

-- Dropping only the archive extension keeps the dir's name a prefix of the
-- archive's, so the two sort adjacent in the listing.
local function stem(name)
	local s = name:gsub("%.tar%.%w+$", ""):gsub("%.%w+$", "")
	return s ~= "" and s or name
end

local function exists(path)
	return fs.cha(Url(path)) ~= nil
end

local function free_dir(parent, base)
	local candidate, n = parent .. "/" .. base, 1
	while exists(candidate) do
		candidate = string.format("%s/%s-%d", parent, base, n)
		n = n + 1
	end
	return candidate
end

local function extract(archive)
	local parent, name = split(archive)
	local dest = free_dir(parent, stem(name))

	local made = fs.create("dir_all", Url(dest))
	local out = made and Command("bsdtar"):arg({ "-xf", archive, "-C", dest }):stderr(Command.PIPED):output()

	local ok = out and out.status.success
	if not ok then
		ya.notify({
			title = "Extract failed",
			content = (out and out.stderr) or ("cannot create " .. dest),
			level = "error",
			timeout = 8,
		})
	end
	return ok and dest or nil
end

local function entry()
	local last
	for _, archive in ipairs(selected_or_hovered()) do
		last = extract(archive) or last
	end
	if last then
		ya.emit("cd", { last, raw = true })
	end
end

return { entry = entry }
