local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.store")
end

local folder

t.describe("keytools store", function()
  t.before_each(function()
    folder = vim.fn.tempname()
  end)

  t.after_each(function()
    vim.fn.delete(folder, "rf")
  end)

  t.it("reads a missing file as no counts", function()
    local store = make_sut()

    local counts = store.read(folder .. "/usage.json")

    t.eq({}, counts)
  end)

  t.it("writes the counts to a file in a new folder and reads them back", function()
    local store = make_sut()
    local path = folder .. "/state/usage.json"

    store.write(path, { ["n gx"] = { ["2026-12-14"] = 2 } }, "2026-12-14", 30)

    t.eq({ ["n gx"] = { ["2026-12-14"] = 2 } }, store.read(path))
  end)

  t.it("adds the new uses to what another session wrote since", function()
    local store = make_sut()
    local path = folder .. "/usage.json"
    store.write(path, { ["n gx"] = { ["2026-12-14"] = 2 } }, "2026-12-14", 30)

    store.write(path, { ["n gx"] = { ["2026-12-14"] = 1 }, ["n gc"] = { ["2026-12-14"] = 1 } }, "2026-12-14", 30)

    t.eq({ ["n gx"] = { ["2026-12-14"] = 3 }, ["n gc"] = { ["2026-12-14"] = 1 } }, store.read(path))
  end)

  t.it("drops the uses older than the last days when it writes", function()
    local store = make_sut()
    local path = folder .. "/usage.json"
    store.write(path, { ["n gx"] = { ["2026-10-01"] = 2 } }, "2026-10-01", 30)

    store.write(path, { ["n gc"] = { ["2026-12-14"] = 1 } }, "2026-12-14", 30)

    t.eq({ ["n gc"] = { ["2026-12-14"] = 1 } }, store.read(path))
  end)

  t.it("reads a file that is not a table of counts as no counts", function()
    local store = make_sut()
    vim.fn.mkdir(folder, "p")
    vim.fn.writefile({ "{ not json" }, folder .. "/broken.json")
    vim.fn.writefile({ "[1, 2]" }, folder .. "/list.json")

    t.eq({ {}, {} }, { store.read(folder .. "/broken.json"), store.read(folder .. "/list.json") })
  end)

  t.it("says it could not write, without raising, when the file cannot be written", function()
    local store = make_sut()
    vim.fn.mkdir(folder, "p")
    vim.fn.writefile({}, folder .. "/plain")

    local ok, written =
      pcall(store.write, folder .. "/plain/usage.json", { ["n gx"] = { ["2026-12-14"] = 1 } }, "2026-12-14", 30)

    t.eq({ true, false }, { ok, written })
  end)
end)
