-- Window and workspace rules, loaded at the end of hyprland.lua.

-- Title bars on floating windows: off everywhere for now. Remove this block to
-- bring them back. The guard is needed: the rule only exists once hyprbars loads.
if hl.plugin and hl.plugin.hyprbars then
	hl.window_rule({ match = { class = ".*" }, ["hyprbars:no_bar"] = true })
end

-- # Mark Gamescope as game content
hl.window_rule({
	match = {
		initial_class = "gamescope",
	},
	workspace = 1,
	content = "game",
	immediate = true,
  opacity = "1.0 0.985",
  tag = "-default-opacity",
})

-- Steam
hl.window_rule({
	match = {
		initial_class = "steam.*",
		initial_title = "Steam",
	},
  float = true,
  center = true,
	workspace = 7,
	size = "1800 1000",
  opacity = "1 0.02 override"
})

hl.window_rule({
	match = {
		initial_class = "steam.*",
		title = "Friends List",
	},
	workspace = 7,
  float = true,
	size = "350 800",
  opacity = "1 0.8 override"
})

if hl.plugin and hl.plugin.hyprbars then
	hl.window_rule({ match = { initial_class = "steam.*" }, ["hyprbars:no_bar"] = true })
end

-- Path of Exile 2
hl.window_rule({
	match = {
		initial_class = "steam_app_2694490",
	},
	workspace = 1,
	content = "game",
	immediate = true,
})

-- Path of Building / SolvedExile
hl.window_rule({
	match = {
		initial_class = "steam_app_4161373750",
	},
	workspace = 6,
})

hl.window_rule({
	match = {
		initial_class = ".*chrome.+solvedexile.*",
	},
	workspace = 6,
})

-- Btop
hl.window_rule({
	match = {
		initial_class = "org.omarchy.btop",
	},
	tag = "+btop",
})

hl.window_rule({
	match = {
		tag = "btop",
	},
	size = "1430 850",
})

-- Spawn apps on last workspaces
hl.window_rule({
	match = {
		initial_class = "[sS]potify",
	},
	workspace = 11,
})

hl.window_rule({
	match = {
		initial_class = "[vV]esktop",
	},
	workspace = 12,
})

hl.window_rule({
	match = {
		initial_class = ".*chrome.+messages.*",
	},
	workspace = 13,
})

hl.window_rule({
	match = {
		initial_class = ".*chrome.+whatsapp.*",
	},
	workspace = 14,
})

hl.window_rule({
	match = {
		initial_class = ".*chrome.+instagram.*",
	},
	workspace = 15,
})

hl.window_rule({
	match = {
		initial_class = ".*chrome.+messenger.*",
	},
	workspace = 16,
})

hl.window_rule({
	match = {
		initial_class = ".*chrome.+keep.*",
	},
	workspace = 17,
})

hl.window_rule({
	match = {
		initial_class = ".*qBittorrent.*",
	},
	workspace = 18,
})

-- Browsers
hl.window_rule({
	match = {
		initial_class = "[oO]pera",
	},
	fullscreen = true,
})

hl.window_rule({
	match = {
		initial_class = "[Ff]loorp",
	},
	fullscreen = true,
  opacity = "1.0 0.985",
  tag = "-default-opacity",
})

hl.window_rule({
	match = {
		initial_class = "([Ff]loorp|xdg-desktop-portal-gtk)",
		initial_title = "(Library|.*File.*Upload.*|.*Folder.*Upload.*)",
	},
	fullscreen = false,
	float = true,
	center = true,
	border_size = 1,
	size = "900 700",
})

hl.window_rule({
	match = {
		initial_class = "([Ff]loorp|xdg-desktop-portal-gtk)",
		initial_title = ".*Removing.*Cookies.*",
	},
	fullscreen = false,
	float = true,
	center = true,
	border_size = 1,
	size = "400 200",
})

-- # Scratchpad-specific tiling
hl.window_rule({
	match = {
		workspace = "special:scratchpad",
	},
	pseudo = true,
	border_size = 1,
	size = "1430 850",
})

hl.workspace_rule({
	workspace = "special:scratchpad",
	gaps_in = 5,
	gaps_out = 15,
})

-- VLC
-- Disable "Resize interface to video size" in preferences
hl.window_rule({
	match = {
		initial_class = "^vlc$",
	},
	float = true,
})

hl.window_rule({
	match = {
		title = ".*VLC.media.player$",
	},
	float = true,
	center = true,
	size = "1430 850",
})

-- Ueberzug
hl.window_rule({
	match = {
		initial_class = ".*ueberzug.*",
	},
	float = true,
	no_anim = true,
	no_focus = true,
	no_dim = true,
	no_shadow = true,
})

-- LocalSend
hl.window_rule({
	match = {
		initial_class = ".*org.localsend.*",
	},
	float = true,
	center = true,
	size = "900 700",
})

-- Kanata follows the focused window: game layer for games, default otherwise.
-- Games are windows tagged "game" or with content type "game" (see rules.lua).
-- kanata-notify.service writes the state file after each switch. It only notifies
-- for manual ones, so automatic ones leave a marker file behind for it.
local kanata_state = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/kanata-state"
local kanata_requested

local function is_game(w)
	if not w then return false end
	if w.content_type == "game" then return true end
	for _, tag in ipairs(w.tags or {}) do
		-- Tags added by window rules end in "*"
		if tag == "game" or tag == "game*" then return true end
	end
	return false
end

local function sync_kanata_layer()
	local file = io.open(kanata_state, "r")
	if not file then return end -- Kanata is off, leave it alone
	local current = file:read("*a")
	file:close()

	local wanted = is_game(hl.get_active_window()) and "game" or "default"
	-- The file lags behind a pending switch, so also compare with the last request
	if wanted == current and (kanata_requested or wanted) == wanted then return end
	kanata_requested = wanted

	local marker = io.open(kanata_state .. "-auto-" .. wanted, "w")
	if marker then marker:close() end

	-- Index of the --cfg in kanata.service: 0 = kanata.kbd, 1 = kanata-g.kbd
	local index = wanted == "game" and 1 or 0
	hl.exec_cmd([[echo '{"ReloadNum":{"index":]] .. index .. [[}}' | socat - TCP:127.0.0.1:5829]])
end

-- Short delay so focus has settled, e.g. after closing a window. One focus change
-- fires several events, so only one sync is queued at a time.
local kanata_sync_queued = false
for _, event in ipairs({ "window.active", "window.destroy", "workspace.active", "workspace.special_active", "monitor.focused" }) do
	hl.on(event, function()
		if kanata_sync_queued then return end
		kanata_sync_queued = true
		hl.timer(function()
			kanata_sync_queued = false
			sync_kanata_layer()
		end, { timeout = 50, type = "oneshot" })
	end)
end

-- Floorp Extensions (Bitwarden)
hl.on("window.open", function(w)
  if w.class ~= "floorp" then return end
  if w.initial_title ~= "Ablaze Floorp" then return end

  local floorp_windows = hl.get_windows({ class = "floorp" })
  if #floorp_windows <= 1 then return end

  hl.dispatch(hl.dsp.window.fullscreen({ action = "unset", window = w }))
  hl.dispatch(hl.dsp.window.float({ action = "set", window = w }))

  local sub
  sub = hl.on("window.title", function(tw)
    if tw.address ~= w.address then return end
    if tw.title == ""
        or tw.title == "Ablaze Floorp"
        or tw.title == "about:blank"
        or tw.title:match("^about:.*Ablaze Floorp$") then return end

    sub:remove()

    if tw.title:match("^Extension:") then
      hl.dispatch(hl.dsp.window.resize({ x = 600, y = 700, window = tw }))
      hl.dispatch(hl.dsp.window.center({ window = tw }))

      for _, fw in ipairs(floorp_windows) do
        if fw.address ~= w.address then
            hl.dispatch(hl.dsp.window.fullscreen({ action = "set", window = fw }))
            hl.dispatch(hl.dsp.focus({ window = tw }))
            break
        end
      end
    else
        hl.dispatch(hl.dsp.window.float({ action = "unset", window = tw }))
        hl.dispatch(hl.dsp.focus({ window = tw }))
    end

  end)
end)
