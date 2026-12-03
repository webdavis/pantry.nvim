local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local s = Helpers.saving("savetools")
local eq = t.eq

local script = { "#!/bin/sh", "echo hello" }

local folder_named = function(name)
  local folder = s.folder() .. "/" .. name
  n.fn.mkdir(folder, "p")
  return folder
end

local existing_script = function(folder, name, executable)
  local path = s.file(folder, name, script)
  n.fn.setfperm(path, executable and "rwxr-xr-x" or "rw-r--r--")
  return path
end

local save_new = function(folder, name, lines)
  local path = folder .. "/" .. (name or "deploy")
  s.open(path)
  s.change(lines or script)
  n.command("silent write")
  return path
end

local is_executable = function(path)
  return n.fn.getfperm(path):sub(3, 3) == "x"
end

t.describe("savetools executable", function()
  Helpers.new_child()

  t.it("a new script in a folder named bin becomes executable, and the notice says why", function()
    s.setup()
    local path = save_new(folder_named("bin"))
    eq(true, is_executable(path))
    eq({ "savetools: made deploy executable, because bin is in executable.always" }, s.notices())
  end)

  t.it("a new script becomes executable when every other script in its folder is", function()
    s.setup()
    local folder = folder_named("tools")
    existing_script(folder, "build", true)
    s.file(folder, "README.md", { "# Tools" })
    local path = save_new(folder)
    eq(true, is_executable(path))
    eq({ "savetools: made deploy executable, because every other script in tools is" }, s.notices())
  end)

  t.it("a new script is left alone when the scripts in its folder are mixed", function()
    s.setup()
    local folder = folder_named("tools")
    existing_script(folder, "build", true)
    existing_script(folder, "library", false)
    local path = save_new(folder)
    eq(false, is_executable(path))
    eq({}, s.notices())
  end)

  t.it("the first script in a folder is left alone, and the notice says so", function()
    s.setup()
    local path = save_new(folder_named("tools"))
    eq(false, is_executable(path))
    eq({ "savetools: left deploy as it is, because tools has no other script to go by" }, s.notices())
  end)

  t.it("a folder in executable.never wins over one in executable.always", function()
    s.setup({ executable = { always = { "hooks" }, never = { "hooks" } } })
    local path = save_new(folder_named("hooks"))
    eq(false, is_executable(path))
  end)

  t.it("a path in executable.always matches that folder and the ones below it", function()
    local root = s.folder()
    s.setup({ executable = { always = { root .. "/project/**" } } })
    n.fn.mkdir(root .. "/project/tools/deep", "p")
    eq(true, is_executable(save_new(root .. "/project/tools/deep")))
  end)

  t.it("a new script in a folder on PATH becomes executable", function()
    s.setup()
    local folder = folder_named("mine")
    n.exec_lua("vim.env.PATH = ... .. ':' .. vim.env.PATH", folder)
    eq(true, is_executable(save_new(folder)))
  end)

  t.it("a file that already exists is never touched", function()
    s.setup()
    local path = existing_script(folder_named("bin"), "deploy", false)
    s.open(path)
    s.change({ "#!/bin/sh", "echo changed" })
    n.command("silent write")
    eq(false, is_executable(path))
  end)

  t.it("a new file that is not a script is left alone", function()
    s.setup()
    local path = save_new(folder_named("bin"), "notes.txt", { "plain text" })
    eq(false, is_executable(path))
    eq({}, s.notices())
  end)

  t.it("executable = false turns the tool off", function()
    s.setup({ executable = false })
    eq(false, is_executable(save_new(folder_named("bin"))))
  end)
end)
