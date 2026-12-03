local M = {}

local function binary(package, target)
  local kind = target.kind[1]
  if kind == "test" then
    return package.name .. "::" .. target.name
  elseif kind == "bin" or kind == "example" or kind == "bench" then
    return package.name .. "::" .. kind .. "/" .. target.name
  elseif kind ~= "custom-build" then
    return package.name
  end
end

local function target_of(packages, file, relative)
  local best, depth, ambiguous = nil, -1, false
  for _, package in ipairs(packages) do
    for _, target in ipairs(package.targets) do
      local id = target.test and binary(package, target)
      local dir = target.src_path:match("^(.*)/")
      local exact = target.src_path == file
      local path = id and dir and relative(dir, file)
      if id and (exact or (path and not path:match("^%.%./"))) then
        local rank = exact and math.huge or #dir
        if rank > depth then
          local module = not exact and path:match("^(.*)%.rs$")
          best = { binary = id, module = module and module:gsub("/mod$", ""):gsub("/", "::") or nil }
          depth, ambiguous = rank, false
        elseif rank == depth then
          ambiguous = true
        end
      end
    end
  end
  return not ambiguous and best or nil
end

M.new = function(deps)
  return function(file, done)
    local manifest = deps.manifest(file)
    if not manifest then
      return done()
    end
    local argv =
      { "cargo", "metadata", "--no-deps", "--format-version=1", "--offline", "--locked", "--manifest-path", manifest }
    return deps.run(argv, function(text)
      local ok, data = pcall(deps.decode, text)
      done(ok and target_of(data.packages, file, deps.relative) or nil)
    end)
  end
end

return M
