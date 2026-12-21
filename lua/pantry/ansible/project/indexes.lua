local index = require("pantry.ansible.project.core.index")

local M = {}

local SLICE_NS = 15 * 1000 * 1000

M.new = function(deps)
  local indexes = {}
  local roots = {}

  local root_of = function(root)
    roots[root] = roots[root] or { parts = {} }
    return roots[root]
  end

  local id_of = function(project, file, kind)
    return table.concat({ file.key, kind, table.concat(project.roles_path, ":") }, "\0")
  end

  local part_of = function(cache, project, file, kind)
    local id = id_of(project, file, kind)
    local memo = cache.parts[file.path]
    if not memo or memo.id ~= id then
      memo = { id = id, part = index.part(project, file, kind) }
      cache.parts[file.path] = memo
    end
    return memo.part
  end

  local each_file = function(project, run)
    local inventories = index.inventories(project)
    for _, file in ipairs(project.files) do
      run(file, index.classify(project, file, inventories))
    end
    for _, template in ipairs(project.templates) do
      run(template, "template")
    end
  end

  local fingerprint = function(project)
    local keys = { table.concat(project.roles_path, ":") }
    for _, list in ipairs({ project.files, project.templates, project.inventory }) do
      for _, file in ipairs(list) do
        keys[#keys + 1] = file.path .. "\0" .. file.key
      end
    end
    return table.concat(keys, "\n")
  end

  -- Builds again only the parts of the files that changed since the last read of the root.
  indexes.read = function(root)
    local project = deps.files.describe(root)
    local cache = root_of(root)
    local print = fingerprint(project)
    if cache.print ~= print then
      local parts, kept = {}, cache.parts
      cache.parts = {}
      each_file(project, function(file, kind)
        cache.parts[file.path] = kept[file.path]
        parts[#parts + 1] = { file = file, kind = kind, part = part_of(cache, project, file, kind) }
      end)
      cache.idx, cache.print = index.assemble(project, parts), print
    end
    return cache.idx
  end

  local sliced = function(cache, items, run, done)
    local at = 1
    local step
    step = function()
      if roots[cache.root] ~= cache then
        return
      end
      local stop = deps.now() + SLICE_NS
      while at <= #items and deps.now() < stop do
        run(items[at])
        at = at + 1
      end
      if at <= #items then
        deps.defer(step)
      else
        done()
      end
    end
    step()
  end

  -- Reads and parses every file of the root in short slices, so the editor stays responsive, then calls done.
  indexes.warm = function(root, done)
    local cache = root_of(root)
    if cache.ready then
      return done()
    elseif cache.waiting then
      cache.waiting[#cache.waiting + 1] = done
      return
    end
    cache.root, cache.waiting = root, { done }
    sliced(cache, deps.files.paths(root), deps.files.load, function()
      local project, files = deps.files.describe(root), {}
      each_file(project, function(file, kind)
        files[#files + 1] = { file = file, kind = kind }
      end)
      sliced(cache, files, function(item)
        part_of(cache, project, item.file, item.kind)
      end, function()
        local waiting = cache.waiting
        cache.ready, cache.waiting = true, nil
        for _, call in ipairs(waiting) do
          call()
        end
      end)
    end)
  end

  indexes.ready = function(root)
    return roots[root] ~= nil and roots[root].ready == true
  end

  indexes.forget = function()
    roots = {}
  end

  return indexes
end

return M
