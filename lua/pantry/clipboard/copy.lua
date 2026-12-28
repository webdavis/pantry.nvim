local M = {}

local plural = function(count, noun)
  return ("%d %s%s"):format(count, noun, count == 1 and "" or "s")
end

M.fit = function(message, width)
  message = message:gsub("[\r\n]+", " ")
  local kept = math.min(vim.fn.strchars(message, true), width)
  while vim.api.nvim_strwidth(message) > width do
    message = vim.fn.strcharpart(message, 0, kept, true)
    kept = kept - 1
  end
  return message
end

M.notice = function(copied, width)
  local text = copied.text
  local text_lines = select(2, text:gsub("\n", "")) + (vim.endswith(text, "\n") and 0 or 1)
  local lines = math.max(text_lines, copied.lines or 1)
  local amount = (lines > 1 or copied.regtype == "V") and plural(lines, "line")
    or plural(vim.fn.strchars(text), "character")
  local candidates = { "Copied " .. (copied.label or amount), "Copied" }
  if copied.label and lines > 1 then
    table.insert(candidates, 1, ("Copied %s (%s)"):format(copied.label, amount))
  end
  if copied.warning then
    candidates = vim.tbl_map(function(message)
      return message .. ": " .. copied.warning
    end, candidates)
  end
  for _, message in ipairs(candidates) do
    if vim.api.nvim_strwidth(message) <= width then
      return message
    end
  end
  return M.fit(candidates[#candidates], width)
end

M.run = function(found, ctx, deps)
  local text, detail, range, warning = found.text(ctx)
  if not text or text == "" then
    deps.notify("Nothing to copy" .. (detail and ": " .. detail or ""), vim.log.levels.WARN)
    return
  end
  local failure = deps.write(text, detail)
  if failure then
    deps.notify("Not copied: " .. failure, vim.log.levels.WARN)
    return
  end
  local lines = found.label and ctx.last_line and ctx.last_line - ctx.first_line + 1
  local copied = { label = found.label, text = text, regtype = detail, lines = lines, warning = warning }
  deps.notify(M.notice(copied, deps.width()), warning and vim.log.levels.WARN or vim.log.levels.INFO)
  if range then
    deps.flash(ctx.buf, range)
  end
end

return M
