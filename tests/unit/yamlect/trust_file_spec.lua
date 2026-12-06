local t = require("test.testutil")
local trust_file = require("pantry.yamlect.trust_file")
local eq = t.eq

local function remove_tree(dir)
  for name, kind in vim.fs.dir(dir) do
    local path = vim.fs.joinpath(dir, name)
    if kind == "directory" then
      remove_tree(path)
    else
      assert(vim.uv.fs_unlink(path))
    end
  end
  assert(vim.uv.fs_rmdir(dir))
end

local function entries(dir)
  local names = {}
  for name in vim.fs.dir(dir) do
    names[#names + 1] = name
  end
  return names
end

t.describe("yamlect trust file", function()
  local dir, previous

  t.before_each(function()
    dir = assert(vim.uv.fs_mkdtemp(vim.fn.tempname() .. ".XXXXXX"))
  end)

  t.after_each(function()
    if previous then
      vim.uv.fs_close(previous)
      previous = nil
    end
    if dir then
      remove_tree(dir)
      dir = nil
    end
  end)

  t.it("atomically replaces the trust file without leaving a temporary file", function()
    local path = vim.fs.joinpath(dir, "trust.json")
    local files = trust_file.new(path)
    local first = '{"/one/.yamlect.lua":"deny"}'
    local second = '{"/two/.yamlect.lua":"deny"}'
    assert(files.write(first))
    previous = assert(vim.uv.fs_open(path, "r", 0))

    local ok = files.write(second)
    local original = vim.uv.fs_read(previous, #first, 0)
    local current = files.read()
    local remaining = entries(dir)

    eq(true, ok)
    eq(first, original)
    eq(second, current)
    eq({ "trust.json" }, remaining)
  end)

  t.it("creates a missing private parent directory and a private store", function()
    local parent = vim.fs.joinpath(dir, "state")
    local path = vim.fs.joinpath(parent, "trust.json")
    local files = trust_file.new(path)

    local ok = files.write("{}")

    eq(true, ok)
    eq(tonumber("700", 8), bit.band(assert(vim.uv.fs_stat(parent)).mode, 511))
    eq(tonumber("600", 8), bit.band(assert(vim.uv.fs_stat(path)).mode, 511))
  end)

  t.it("reads a missing file as empty", function()
    local files = trust_file.new(vim.fs.joinpath(dir, "missing.json"))

    local contents, problem = files.read()

    eq("", contents)
    eq(nil, problem)
  end)

  t.it("reports a problem for a non-file store", function()
    local files = trust_file.new(dir)

    local contents, problem = files.read()

    eq(nil, contents)
    eq(true, problem ~= nil)
  end)

  t.it("cleans up the temporary file if replacing the existing store fails", function()
    local path = vim.fs.joinpath(dir, "trust.json")
    local uv = setmetatable({
      fs_rename = function()
        return nil, "cannot rename store"
      end,
    }, { __index = vim.uv })
    local files = trust_file.new(path, uv)
    assert(trust_file.new(path).write("{}"))

    local ok, problem = files.write('{"new":"deny"}')

    eq(nil, ok)
    eq("cannot rename store", problem)
    eq("{}", files.read())
    eq({ "trust.json" }, entries(dir))
  end)

  t.it("does not replace the store with a short write", function()
    local path = vim.fs.joinpath(dir, "trust.json")
    local uv = setmetatable({
      fs_write = function(fd, text, offset)
        return vim.uv.fs_write(fd, text:sub(1, -2), offset)
      end,
    }, { __index = vim.uv })
    local files = trust_file.new(path, uv)
    assert(trust_file.new(path).write("{}"))

    local ok, problem = files.write('{"new":"deny"}')

    eq(nil, ok)
    eq("short write to trust file", problem)
    eq("{}", files.read())
  end)

  t.it("does not publish a store when syncing the temporary file fails", function()
    local path = vim.fs.joinpath(dir, "trust.json")
    local uv = setmetatable({
      fs_fsync = function()
        return nil, "cannot sync store"
      end,
    }, { __index = vim.uv })
    local files = trust_file.new(path, uv)
    assert(trust_file.new(path).write("{}"))

    local ok, problem = files.write('{"new":"deny"}')

    eq(nil, ok)
    eq("cannot sync store", problem)
    eq("{}", files.read())
  end)

  t.it("reports a named pipe without waiting for a writer", function()
    local flags = { O_NONBLOCK = 4 }
    local files = trust_file.new("/state/trust.json", {
      constants = flags,
      fs_open = function(_, mode)
        if mode == flags.O_NONBLOCK then
          return 1
        end
        return nil, "opening would wait for a writer"
      end,
      fs_fstat = function()
        return { type = "fifo" }
      end,
      fs_close = function()
        return true
      end,
    })

    local contents, problem = files.read()

    eq(nil, contents)
    eq("trust store is not a regular file", problem)
  end)
end)
