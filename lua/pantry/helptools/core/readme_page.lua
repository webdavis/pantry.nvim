local description_of = function(lines)
  local paragraph, title = {}, nil
  for _, line in ipairs(lines) do
    if line:match("^%s*$") then
      if #paragraph > 0 then
        break
      end
    elseif line:match("^#") then
      title = title or vim.trim(line:gsub("^#+", ""))
    else
      paragraph[#paragraph + 1] = vim.trim(line)
    end
  end
  return #paragraph > 0 and table.concat(paragraph, " ") or title or ""
end

return function(readme)
  local lines = vim.split(readme.markdown, "\n", { plain = true })
  return { ("*%s.txt*  %s"):format(readme.plugin, description_of(lines)) }
end
