local width = require("pantry.helptools.core.readme_page.width")

return function(line)
  if width.of(line) <= width.columns then
    return { line }
  end
  local lead = line:match("^%s*[-*+]%s+") or line:match("^%s*%d+[.)]%s+") or line:match("^%s*")
  local indent = (" "):rep(width.of(lead))
  local rows, row, fresh = {}, lead, true
  for word in line:sub(#lead + 1):gmatch("%S+") do
    if not fresh and width.of(row) + 1 + width.of(word) > width.columns then
      rows[#rows + 1] = row
      row, fresh = indent, true
    end
    row, fresh = row .. (fresh and "" or " ") .. word, false
  end
  rows[#rows + 1] = row
  return rows
end
