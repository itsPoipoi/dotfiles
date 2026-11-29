-- Force hidden files on inside these folders (and their subfolders).
-- On leaving, restore whatever the hidden state was before entering.
-- Outside these folders, the hidden state is never touched.
local show_hidden_in = {
	os.getenv("HOME") .. "/dotfiles",
}

local function inside(cwd)
	for _, dir in ipairs(show_hidden_in) do
		if cwd == dir or cwd:find(dir .. "/", 1, true) == 1 then
			return true
		end
	end
	return false
end

local was_inside = false
local saved = nil

local function setup()
	ps.sub("cd", function()
		local now_inside = inside(tostring(cx.active.current.cwd))
		if now_inside and not was_inside then
			saved = cx.active.pref.show_hidden
			ya.emit("hidden", { "show" })
		elseif was_inside and not now_inside and saved ~= nil then
			ya.emit("hidden", { saved and "show" or "hide" })
			saved = nil
		end
		was_inside = now_inside
	end)
end

return { setup = setup }
