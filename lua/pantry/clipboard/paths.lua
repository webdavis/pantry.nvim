local location = require("pantry.clipboard.location")
local or_miss = require("pantry.clipboard.or_miss")

local no_file = "the buffer has no file"

local path_and_lines = function(ctx)
  local path, reason = location.path(ctx)
  return or_miss(path and path .. ":" .. location.lines(ctx), reason or no_file)
end

return {
  filename = {
    desc = "Copy the file name",
    text = function(ctx)
      return or_miss(vim.fs.basename(ctx.path), no_file)
    end,
  },
  absolute_path = {
    desc = "Copy the absolute path",
    text = function(ctx)
      return or_miss(ctx.path, no_file)
    end,
  },
  folder = {
    desc = "Copy the folder",
    text = function(ctx)
      return or_miss(ctx.path ~= "" and vim.fs.dirname(ctx.path), no_file)
    end,
  },
  relative_path = {
    desc = "Copy the path from the project root",
    text = function(ctx)
      local path, reason = location.path(ctx)
      return or_miss(path, reason or no_file)
    end,
  },
  path_line = {
    desc = "Copy the path and the line number",
    text = path_and_lines,
  },
  path_lines = {
    desc = "Copy the path and the selected line numbers",
    mode = "x",
    text = path_and_lines,
  },
}
