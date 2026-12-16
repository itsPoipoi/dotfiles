-- Classic global workspaces: replaces Omarchy 4.5's per-monitor workspace
-- module (default/hypr/monitor-workspaces.lua). Loaded in its place by
-- hyprland.lua, with the same API the default bindings call. Workspaces are
-- plain global numbers again; which monitor holds one is decided by Hyprland
-- and the workspace rules in workspaces.lua.

local M = { slots = 10 }

local function action(fn, expression)
  o.bind_expressions[fn] = expression
  return fn
end

local function literal(value)
  if value == nil then return "nil" end
  return string.format("%q", value)
end

function M.workspace_id(_, slot)
  return slot
end

function M.focus(slot)
  return action(function()
    hl.dispatch(hl.dsp.focus({ workspace = tostring(slot) }))
  end, "o.workspaces.focus(" .. slot .. ")")
end

function M.move_window(slot, follow)
  return action(function()
    hl.dispatch(hl.dsp.window.move({ workspace = tostring(slot), follow = follow ~= false }))
  end, "o.workspaces.move_window(" .. slot .. (follow == false and ", false" or "") .. ")")
end

function M.move_to_monitor(direction)
  return action(function()
    -- Hyprland reports a move toward no monitor as an error on screen.
    local target = hl.get_monitor(direction)
    if target then
      hl.dispatch(hl.dsp.workspace.move({ monitor = target.name }))
    end
  end, "o.workspaces.move_to_monitor(" .. literal(direction) .. ")")
end

function M.move_window_to_monitor(direction)
  return action(function()
    local target = hl.get_monitor(direction)
    if target then
      hl.dispatch(hl.dsp.window.move({ monitor = target.name }))
    end
  end, "o.workspaces.move_window_to_monitor(" .. literal(direction) .. ")")
end

function M.reconcile() end

-- Each monitor's identity (make, model and serial), keyed by connector, which
-- default/hypr/monitor-settings.lua looks saved display settings up by. A pair
-- reporting the same is numbered in connector order.
function M.identities()
  local monitors = {}
  for _, monitor in ipairs(hl.get_monitors()) do
    if not monitor.is_mirror then
      monitors[#monitors + 1] = monitor
    end
  end
  table.sort(monitors, function(left, right) return left.name < right.name end)

  local identities, count = {}, {}
  for _, monitor in ipairs(monitors) do
    local description = monitor.description or ""
    if description == "" then description = monitor.name end
    count[description] = (count[description] or 0) + 1
    identities[monitor.name] = count[description] > 1 and (description .. " #" .. count[description]) or description
  end

  return identities
end

o.workspaces = M

return M
