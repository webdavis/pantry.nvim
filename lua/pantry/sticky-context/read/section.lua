local M = {}

M.of = function(text)
  local found = { words = 0, tasks = { done = 0, total = 0 } }
  for line in text:gmatch("[^\n]+") do
    local box = line:match("^%s*[-*+] %[([ xX])%]")
    for word in line:gsub("^%s*[-*+] %[[ xX]%]", ""):gmatch("%S+") do
      found.words = found.words + (word:find("%w") and 1 or 0)
    end
    if box then
      found.tasks.total = found.tasks.total + 1
      found.tasks.done = found.tasks.done + (box == " " and 0 or 1)
    end
  end
  return found
end

return M
