local editor = {
  "api",
  "fn",
  "uv",
  "loop",
  "cmd",
  "bo",
  "wo",
  "o",
  "opt",
  "opt_local",
  "opt_global",
  "g",
  "b",
  "w",
  "t",
  "v",
  "env",
  "treesitter",
  "lsp",
  "diagnostic",
  "keymap",
  "notify",
  "ui",
  "system",
  "schedule",
  "schedule_wrap",
  "defer_fn",
  "go",
  "hl",
  "on_key",
  "health",
  "filetype",
  "_core",
}
local patterns = { "%f[%w_.]io%.", "%f[%w_.]os%.", "%f[%w_.]vim%s*%[", "%f[%w_.]vim%.fs%f[^%w_.]" }
for _, name in ipairs(editor) do
  patterns[#patterns + 1] = "%f[%w_.]vim%." .. name .. "%f[^%w_]"
end
local pure_fs = { joinpath = true, normalize = true, basename = true, dirname = true }

local calls_out = function(line)
  for _, pattern in ipairs(patterns) do
    if line:find(pattern) then
      return true
    end
  end
  for name in line:gmatch("%f[%w_.]vim%.fs%.([%w_]*)") do
    if not pure_fs[name] then
      return true
    end
  end
  return false
end

local found = 0
for name, kind in vim.fs.dir("lua/pantry", { depth = math.huge }) do
  local path = "lua/pantry/" .. name
  if kind == "file" and path:match("%.lua$") and (path:match("/core/") or path:match("/present/")) then
    local number = 0
    for line in io.lines(path) do
      number = number + 1
      if calls_out(line) then
        found = found + 1
        print(("%s:%d: %s"):format(path, number, vim.trim(line)))
      end
    end
  end
end

if found > 0 then
  print(found .. " editor or system calls in pure files. Move them to the jar's shell and pass in what they read.")
  os.exit(1)
end
