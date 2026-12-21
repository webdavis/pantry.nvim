local description_of = function(lines)
  local paragraph = {}
  for _, line in ipairs(lines) do
    if line:match("^%s*$") then
      if #paragraph > 0 then
        break
      end
    elseif not line:match("^#") then
      paragraph[#paragraph + 1] = vim.trim(line)
    end
  end
  return table.concat(paragraph, " ")
end

return function(readme)
  local lines = vim.split(readme.markdown, "\n", { plain = true })
  return { ("*%s.txt*  %s"):format(readme.plugin, description_of(lines)) }
end
