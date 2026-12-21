local topics = require("pantry.helptools.core.topics")

return function(pages, query)
  local rows, needle = {}, query:lower()
  for _, page in ipairs(pages) do
    local sections = topics({ page })
    for number, line in ipairs(page.lines) do
      if line:lower():find(needle, 1, true) then
        local section = vim.iter(sections):rev():find(function(topic)
          return topic.line <= number
        end)
        rows[#rows + 1] = {
          tag = section and section.tag,
          plugin = section and section.plugin,
          file = page.file,
          line = number,
          text = line,
        }
      end
    end
  end
  return rows
end
