local JAR = "pantry.sticky-context."

return function(module)
  local environment
  local loaded = {}
  local core = module:sub(1, 5) == "core."
  local function import(name)
    assert(not (core and name:find(JAR .. "present.", 1, true)), "sticky-context core cannot load presentation")
    if not loaded[name] then
      local file = assert(package.searchpath(name, package.path))
      loaded[name] = setfenv(assert(loadfile(file)), environment)()
    end
    return loaded[name]
  end
  environment = setmetatable({ vim = false, require = import }, { __index = _G })
  environment._G = environment
  return import(JAR .. module)
end
