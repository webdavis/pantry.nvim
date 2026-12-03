local t = require("test.testutil")
local Rules = require("pantry.autosave.rules")

local BUF = 7

local make_sut = function(file)
  file = file or {}
  local probe = {
    path = function()
      return file.path or "/work/project/note.txt"
    end,
    git_operation = function()
      return file.git_operation
    end,
    has_conflict_markers = function()
      return file.has_conflict_markers == true
    end,
  }
  return Rules.new(probe)
end

local config_with = function(options)
  return vim.tbl_extend("force", { paths = { on = {}, off = {} } }, options or {})
end

t.describe("autosave rules", function()
  t.it("save a file that no rule holds", function()
    local sut = make_sut()

    t.eq({ saves = true, reason = "no rule holds it" }, sut.decide(BUF, config_with()))
  end)

  t.it("hold a file while its repository is in a git operation", function()
    local sut = make_sut({ git_operation = "rebase" })

    t.eq({ saves = false, reason = "a git rebase is in progress" }, sut.decide(BUF, config_with()))
  end)

  t.it("hold a buffer that has conflict markers", function()
    local sut = make_sut({ has_conflict_markers = true })

    t.eq({ saves = false, reason = "the buffer has conflict markers" }, sut.decide(BUF, config_with()))
  end)

  t.it("hold a file under a path in paths.off", function()
    local sut = make_sut({ path = "/work/project/config/app.toml" })
    local config = config_with({ paths = { off = { "/work/project/config/**" } } })

    t.eq({ saves = false, reason = "the file is under paths.off" }, sut.decide(BUF, config))
  end)

  t.it("save a file under a path in paths.on", function()
    local sut = make_sut({ path = "/work/notes/today.md" })
    local config = config_with({ paths = { on = { "/work/notes/**" } } })

    t.eq(true, sut.decide(BUF, config).saves)
  end)

  t.it("hold a file outside paths.on once any path is listed", function()
    local sut = make_sut({ path = "/work/project/note.txt" })
    local config = config_with({ paths = { on = { "/work/notes/**" } } })

    t.eq({ saves = false, reason = "the file is outside paths.on" }, sut.decide(BUF, config))
  end)

  t.it("hold a file that paths.off and paths.on both list", function()
    local sut = make_sut({ path = "/work/notes/private/key.md" })
    local config = config_with({ paths = { on = { "/work/notes/**" }, off = { "/work/notes/private/**" } } })

    t.eq("the file is under paths.off", sut.decide(BUF, config).reason)
  end)

  t.it("name the git operation before the conflict markers", function()
    local sut = make_sut({ git_operation = "merge", has_conflict_markers = true })

    t.eq("a git merge is in progress", sut.decide(BUF, config_with()).reason)
  end)

  t.it("save when `when` says so, whatever the other rules say", function()
    local sut = make_sut({ git_operation = "rebase" })
    local config = config_with({
      when = function()
        return true
      end,
    })

    t.eq({ saves = true, reason = "when decided" }, sut.decide(BUF, config))
  end)

  t.it("hold when `when` says so, whatever the other rules say", function()
    local sut = make_sut()
    local config = config_with({
      when = function()
        return false
      end,
    })

    t.eq({ saves = false, reason = "when decided" }, sut.decide(BUF, config))
  end)

  t.it("follow the other rules when `when` gives no answer", function()
    local sut = make_sut({ git_operation = "rebase" })
    local config = config_with({ when = function() end })

    t.eq(false, sut.decide(BUF, config).saves)
  end)

  t.it("ask `when` about the buffer being saved", function()
    local asked
    local config = config_with({
      when = function(buf)
        asked = buf
      end,
    })

    make_sut().decide(BUF, config)

    t.eq(BUF, asked)
  end)
end)
