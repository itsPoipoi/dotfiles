--- @since 26.9.1
--- @sync entry
--- Send the selected (or hovered) files and directories with localsend-cli.
---
--- Usage in keymap.toml:
---   { on = "<C-l>", run = "plugin localsend-cli", desc = "Send via LocalSend (pick device)" }
---   { on = "<A-l>", run = "plugin localsend-cli -- --pick", desc = "Send via LocalSend to alias/IP" }
---   { on = "<C-L>", run = "plugin localsend-cli -- --to=MyPhone", desc = "Send to MyPhone" }
---
--- Sends with a known target (--to, or a name typed at the --pick prompt) run in
--- the background as a Yazi task with progress. Without a target, localsend-cli's
--- interactive device picker is shown in the foreground.

-- The entry runs in sync context so the work can be wrapped in ya.async():
-- cancelling the task then drops the coroutine, which kills localsend-cli.

local function get_paths()
	local tab, paths = cx.active, {}
	for _, v in pairs(tab.selected) do
		-- Yazi >= 26 yields File objects here; older versions yield Urls
		local url = type(v) == "userdata" and v.url or v
		paths[#paths + 1] = tostring(url or v)
	end
	if #paths == 0 and tab.current.hovered then
		paths[1] = tostring(tab.current.hovered.url)
	end
	return paths
end

local function notify(level, s, ...)
	ya.notify { title = "LocalSend", content = string.format(s, ...), level = level, timeout = 5 }
end

local function shell_quote(s)
	return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function strip_ansi(s)
	return (s:gsub("\27%[[%d;?]*[%a@]", ""):gsub("\27%][^\7]*\7", ""):gsub("\27[%(%)][%w]", ""))
end

-- Turn localsend-cli output into the final result notification.
local function report(out)
	local sent = out:match("S [^\r\n]-: (Sent [^\r\n]+)")
	local declined = out:match("S ([^\r\n]-): Declined")
	local error_msg = out:match("Error: ([^\r\n]+)")

	if sent then
		notify("info", "%s", sent)
		return true
	elseif declined then
		notify("warn", "Declined by %s", declined)
		return false, "Declined by " .. declined
	elseif error_msg then
		notify("error", "%s", error_msg)
		return false, error_msg
	end
	notify("warn", "LocalSend cancelled")
	return false, "Cancelled"
end

local UNITS = { B = 1, KB = 1e3, kB = 1e3, MB = 1e6, GB = 1e9, TB = 1e12, KiB = 1024, MiB = 1024 ^ 2, GiB = 1024 ^ 3, TiB = 1024 ^ 4 }
local function bytes(n, unit) return math.floor(tonumber(n) * (UNITS[unit] or 1)) end

-- Foreground: run localsend-cli's TUI under script(1), which keeps a real TTY
-- while logging output (localsend-cli exits 0 even when cancelled or failed).
local function send_foreground(args)
	local quoted = {}
	for i, a in ipairs(args) do
		quoted[i] = shell_quote(a)
	end
	local log = os.tmpname()

	local permit = ui.hide()
	local child, err = Command("script")
		:arg({ "-q", "-e", "-c", "localsend-cli " .. table.concat(quoted, " "), log })
		:stdin(Command.INHERIT)
		:stdout(Command.INHERIT)
		:stderr(Command.INHERIT)
		:spawn()

	if not child then
		permit:drop()
		os.remove(log)
		return notify("error", "Failed to start localsend-cli: %s", err)
	end

	child:wait()
	permit:drop()

	local out = ""
	local fh = io.open(log, "r")
	if fh then
		out = fh:read("*a") or ""
		fh:close()
	end
	os.remove(log)
	report(strip_ansi(out))
end

-- Background: run as a Yazi task, parsing the progress bar into task progress.
local function send_background(args, to, count, shared)
	-- Cancelling the task cancels this coroutine's scope, which just drops it
	-- (localsend-cli would keep running), so a sibling watcher kills the process.
	shared.scope = rt.scope()
	local task = ya.task("custom", { pool = "none", scope = rt.scope(), progress = true })
		:name(string.format("LocalSend %d item%s to %s", count, count == 1 and "" or "s", to))
		:spawn()
	if not task:acquire() then
		return
	end
	task:progress { total = count }

	local child, err = Command("localsend-cli")
		:arg(args)
		:stdin(Command.NULL)
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:spawn()
	if not child then
		notify("error", "Failed to start localsend-cli: %s", err)
		return task:fail("Failed to start localsend-cli: " .. tostring(err))
	end

	shared.pid = child:id()

	local out, pending = "", ""
	local workload, processed = 0, 0
	local function handle_line(line)
		line = strip_ansi(line)
		if line:match("%S") then
			out = out .. line .. "\n"
		end
		-- e.g. "S Phone [-----] 12.3 MB / 30.0 MB [5.1 MB/s] [ETA: 3s]"
		local d, du, t, tu = line:match("([%d.]+) (%a+) / ([%d.]+) (%a+)")
		if d then
			local total, done = bytes(t, tu), bytes(d, du)
			if total > workload then
				task:progress { workload = total - workload }
				workload = total
			end
			if done > processed then
				task:progress { processed = done - processed }
				processed = done
			end
		elseif line:match("%S") then
			task:log(line)
		end
	end

	while true do
		local data, event = child:read(4096)
		if event == 2 then break end
		if type(data) == "table" then
			data = string.char(table.unpack(data))
		end
		-- Progress redraws use "\r" or ESC[1G ESC[2K instead of newlines
		pending = (pending .. data):gsub("\27%[1G", "\n"):gsub("\r", "\n")
		for line in pending:gmatch("([^\n]*)\n") do
			handle_line(line)
		end
		pending = pending:match("[^\n]*$")
	end
	if pending ~= "" then handle_line(pending) end
	child:wait()

	local ok, reason = report(out)
	if ok then
		if workload > processed then task:progress { processed = workload - processed } end
		task:progress { success = count }
		task:succeed()
	else
		task:fail(reason)
	end
end

-- Runs outside the send coroutine; kills localsend-cli if its task is cancelled.
local function watch(shared)
	while not shared.done do
		if shared.scope and shared.scope:cancelled() then
			if shared.pid then
				Command("kill"):arg({ tostring(shared.pid) }):status()
				notify("warn", "LocalSend cancelled")
			end
			return
		end
		ya.sleep(0.25)
	end
end

local function run(st, job, paths, shared)
	local to = job.args.to
	if job.args.pick then
		local value, event = ya.input {
			title = "LocalSend to (alias or IP, empty = choose interactively):",
			value = st.last_target or "",
			pos = { "top-center", y = 3, w = 50 },
		}
		if event ~= 1 then return end
		to = value
	end
	if to == "" then to = nil end

	local args = { "send" }
	if to then
		st.last_target = to
		args[#args + 1] = "--to"
		args[#args + 1] = to
	end
	args[#args + 1] = "--"
	for _, p in ipairs(paths) do
		args[#args + 1] = p
	end

	if to and not job.args.fg then
		send_background(args, to, #paths, shared)
	else
		send_foreground(args)
	end
end

return {
	entry = function(st, job)
		local paths = get_paths()
		if #paths == 0 then
			return notify("warn", "Nothing selected or hovered")
		end
		local shared = {}
		ya.async(function() watch(shared) end)
		ya.async(function()
			local ok, err = pcall(run, st, job, paths, shared)
			shared.done = true
			if not ok then error(err) end
		end)
	end,
}
