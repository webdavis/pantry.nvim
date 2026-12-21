local plugin_of = function(file)
  return (file:match("([^/]+)%.txt$") or file):gsub("%-reference$", "")
end

return function(pages)
  local rows = {}
  for _, page in ipairs(pages) do
    for number, line in ipairs(page.lines) do
      local section, tag = line:match("^(.-)%s+%*([^*%s|]+)%*$")
      if number == 1 and not tag then
        tag, section = line:match("^%*([^*%s|]+)%*%s*(.*)$")
      end
      if tag then
        rows[#rows + 1] = {
          tag = tag,
          plugin = plugin_of(page.file),
          section = section ~= "" and section or vim.trim(page.lines[number + 1] or ""),
          file = page.file,
          line = number,
        }
      end
    end
  end
  return rows
end
