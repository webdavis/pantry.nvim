local calls = require("pantry.sticky-context.read.calls")

local M = {}

local append = function(list, more)
  for _, item in ipairs(more) do
    list[#list + 1] = item
  end
  return list
end

M.new = function(deps)
  return function(doc, fn, name, done)
    local word = deps.text_of(name, doc.source)
    local definitions, local_count, local_names = calls.count_by_name(doc, word, fn, deps.text_of)
    local function answer(count, names)
      done({ callers = { count = count, approximate = true, names = names } })
    end
    if definitions ~= 1 then
      return answer(local_count, local_names)
    end
    return deps.search(doc, word, function(files)
      if not files then
        return answer(local_count, local_names)
      end
      local pending, count, unique = 1, local_count, true
      local names = append({}, local_names)
      local seen = { [doc.file] = true }
      local function finish()
        pending = pending - 1
        if pending == 0 then
          if unique then
            answer(count, names)
          else
            answer(local_count, local_names)
          end
        end
      end
      local function inspect(file)
        if not seen[file] then
          seen[file] = true
          pending = pending + 1
          deps.document(file, function(other)
            if other and other.language == doc.language then
              local declarations, callers, found = calls.count_by_name(other, word, nil, deps.text_of)
              unique = unique and declarations == 0
              count = count + callers
              append(names, found)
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
