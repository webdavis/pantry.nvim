local calls = require("pantry.sticky-context.read.calls")

local M = {}

M.new = function(deps)
  return function(doc, fn, name, done)
    local word = deps.text_of(name, doc.source)
    local definitions, local_count = calls.count_by_name(doc, word, fn, deps.text_of)
    local function answer(count)
      done({ callers = { count = count, approximate = true } })
    end
    if definitions ~= 1 then
      return answer(local_count)
    end
    return deps.search(doc, word, function(files)
      if not files then
        return answer(local_count)
      end
      local pending, count, unique = 1, local_count, true
      local seen = { [doc.file] = true }
      local function finish()
        pending = pending - 1
        if pending == 0 then
          answer(unique and count or local_count)
        end
      end
      local function inspect(file)
        if not seen[file] then
          seen[file] = true
          pending = pending + 1
          deps.document(file, function(other)
            if other and other.language == doc.language then
              local declarations, callers = calls.count_by_name(other, word, nil, deps.text_of)
              unique = unique and declarations == 0
              count = count + callers
            end
            finish()
          end)
        end
      end
      for _, file in ipairs(files) do
        inspect(file)
      end
      for _, file in ipairs(deps.loaded_files(doc)) do
        inspect(file)
      end
      finish()
    end)
  end
end

return M
