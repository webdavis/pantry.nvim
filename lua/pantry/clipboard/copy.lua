local M = {}

local preview_limit = 60

M.preview = function(text)
  local lines = vim.split((text:gsub("\n$", "")), "\n", { plain = true })
  local first = lines[1]
  if vim.fn.strchars(first) > preview_limit then
    first = vim.fn.strcharpart(first, 0, preview_limit) .. "..."
  end
  if #lines > 1 then
    return ("%s (%d lines)"):format(first, #lines)
  end
  return first
end

M.run = function(found, ctx, deps)
  local text, detail, range = found.text(ctx)
  if not text or text == "" then
    deps.notify("Nothing to copy" .. (detail and ": " .. detail or ""), vim.log.levels.WARN)
    return
  end
  deps.write(text, detail)
  deps.notify("Copied: " .. M.preview(text), vim.log.levels.INFO)
  if range then
    deps.flash(ctx.buf, range)
  end
end

return M
