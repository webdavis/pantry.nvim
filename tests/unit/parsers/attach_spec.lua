local t = require("test.testutil")
local Attach = require("pantry.parsers.attach")
local eq = t.eq

local make_sut = function(ignore)
  local sut = { loaded = {}, available = {}, started = {}, queued = {} }
  sut.aliases = { checkhealth = "vimdoc" }
  sut.attach = Attach.new({
    ignore = ignore,
    language_for = function(filetype)
      return sut.aliases[filetype]
    end,
    start = function(_, language)
      if sut.loaded[language] then
        table.insert(sut.started, language)
      end
      return sut.loaded[language] == true
    end,
    available = function()
      return sut.available
    end,
    queue = {
      add = function(_, language)
        table.insert(sut.queued, language)
      end,
    },
  })
  return sut
end

t.describe("parsers attach", function()
  t.it("queues the registered language for an aliased filetype", function()
    local sut = make_sut()
    sut.aliases.custom = "python"
    sut.available = { "python" }

    sut.attach(1, "custom")

    eq({ "python" }, sut.queued)
  end)

  t.it("a parser that is loaded but not listed is started and not queued", function()
    local sut = make_sut()
    sut.loaded.c = true

    sut.attach(1, "c")

    eq({ { "c" }, {} }, { sut.started, sut.queued })
  end)

  t.it("a language that is listed but not built is queued", function()
    local sut = make_sut()
    sut.available = { "unbuilt" }

    sut.attach(1, "unbuilt")

    eq({ "unbuilt" }, sut.queued)
  end)

  t.it("a filetype with nothing to install is never queued", function()
    local sut = make_sut()
    sut.available = { "unbuilt" }

    for _, filetype in ipairs({ "snacks_notif", "someplugin.notes", "OverseerOutput" }) do
      sut.attach(1, filetype)
    end

    eq({}, sut.queued)
  end)

  t.it("a language the list gains later is queued the next time a buffer asks", function()
    local sut = make_sut()
    sut.attach(1, "gained")
    sut.available = { "gained" }

    sut.attach(2, "gained")

    eq({ "gained" }, sut.queued)
  end)

  t.it("checkhealth is left alone by default, though its language has a parser", function()
    local sut = make_sut()
    sut.loaded.vimdoc = true
    sut.available = { "vimdoc" }

    sut.attach(1, "checkhealth")

    eq({ {}, {} }, { sut.started, sut.queued })
  end)

  t.it("an ignore table from the user replaces the default", function()
    local sut = make_sut({ c = true })
    sut.loaded.c = true
    sut.loaded.vimdoc = true

    sut.attach(1, "c")
    sut.attach(2, "checkhealth")

    eq({ "vimdoc" }, sut.started)
  end)
end)
