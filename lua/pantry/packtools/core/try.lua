local source = require("pantry.packtools.core.source")

local M = {}

M.plan = function(written)
  local origin, wrong = source.read(written)
  if wrong then
    return { problem = { plugin = written, field = "src", message = wrong } }
  end
  return origin
end

M.entry = function(name, src)
  local named = source.read(src).name == name and "" or (", name = %q"):format(name)
  return ("{ src = %q%s }"):format(src, named)
end

local listed_names = function(plugins)
  local names = {}
  for _, plugin in ipairs(plugins) do
    local origin = type(plugin) == "table" and type(plugin.src) == "string" and source.read(plugin.src)
    local name = type(plugin) == "table" and plugin.name or (origin and origin.name)
    if name then
      names[name] = true
    end
  end
  return names
end

M.stale = function(tried, plugins)
  local listed, gone = listed_names(plugins), {}
  for name, plugin in vim.spairs(tried) do
    if not plugin.kept or listed[name] then
      gone[#gone + 1] = name
    end
  end
  return gone
end

M.kept = function(tried, plugins)
  local listed, staying = listed_names(plugins), {}
  for name, plugin in vim.spairs(tried) do
    if plugin.kept and not listed[name] then
      staying[#staying + 1] = name
    end
  end
  return staying
end

M.clean_run = function(nvim, install, tmp)
  local env = {}
  for _, kind in ipairs({ "CACHE", "CONFIG", "DATA", "STATE" }) do
    env["XDG_" .. kind .. "_HOME"] = tmp .. "/" .. kind:lower()
  end
  return { argv = { nvim, "--clean", "-c", install }, env = env }
end

local quoted = function(text)
  return "'" .. text:gsub("'", [['\'']]) .. "'"
end

M.shell = function(run)
  local parts = { "env" }
  for name, value in vim.spairs(run.env) do
    parts[#parts + 1] = quoted(name .. "=" .. value)
  end
  for _, arg in ipairs(run.argv) do
    parts[#parts + 1] = quoted(arg)
  end
  return table.concat(parts, " ")
end

M.try_clean = function(ports)
  return function(written)
    local plan = M.plan(written)
    if plan.problem then
      return { plan.problem }
    end
    local tmp = ports.temp_dir()
    local run = M.clean_run(ports.nvim, ports.install_command(plan.src), tmp)
    local row = { plugin = plan.name, command = M.shell(run) }
    if ports.has_screen() then
      ports.open_terminal(run, function()
        ports.remove_dir(tmp)
      end)
      row.opened = true
    end
    return { row }
  end
end

M.try = function(ports)
  return function(written)
    local plan = M.plan(written)
    if plan.problem then
      return { plan.problem }
    end
    local path = ports.clone(plan.src, plan.name)
    ports.use_path(path)
    local tried = ports.tried.read()
    tried[plan.name] = { src = plan.src }
    ports.tried.write(tried)
    return { { plugin = plan.name, path = path, message = "loaded for this Neovim only", info = true } }
  end
end

M.keep = function(ports)
  return function(name)
    local tried = ports.tried.read()
    if not tried[name] then
      return { { plugin = name, message = "was not tried" } }
    end
    tried[name].kept = true
    ports.tried.write(tried)
    return { { plugin = name, entry = M.entry(name, tried[name].src) } }
  end
end

return M
