local config_spot = require("pantry.helptools.core.config_spot")

local say = function(text)
  vim.notify("helptools: " .. text, vim.log.levels.INFO)
end

local copy = function(_, at)
  local text = at.kind == "setting" and ("%s = %s"):format(at.name, at.value) or at.name
  if not text then
    return say("nothing to copy here")
  end
  vim.fn.setreg('"', text)
  vim.fn.setreg("+", text)
  say("copied " .. text)
end

local config = function(state, at)
  local spot = config_spot(state.ports.config_files(), state.plugin, at.name)
  if not spot then
    return say("your config does not set up " .. state.plugin)
  end
  vim.cmd(("tabedit +%d %s"):format(spot.line, vim.fn.fnameescape(spot.path)))
end

local web = function(page)
  return function(state)
    local found = state.ports.web(state.plugin)
    if not found then
      return say(state.plugin .. " has no GitHub address")
    end
    state.ports.open(page, found)
  end
end

return {
  {
    "y",
    "copy",
    kinds = { setting = true, command = true, ["function"] = true, link = true, section = true },
    run = copy,
  },
  { "gc", "my config", kinds = { setting = true }, run = config },
  { "gx", "github", kinds = { page = true }, run = web("repo") },
  { "gi", "issues", run = web("issues") },
  { "gp", "pull requests", run = web("pulls") },
}
