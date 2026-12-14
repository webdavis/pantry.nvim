local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.config")
end

local problem = function(labels)
  return select(2, pcall(make_sut().resolve, { labels = labels }))
end

t.describe("keytools config of labels", function()
  t.it("labels no key by default, and takes modes to keys to descriptions", function()
    local config = make_sut()

    t.eq({}, config.resolve({}).labels)
    t.eq(true, (pcall(config.resolve, { labels = { o = { ib = "balanced ( [ {" }, xo = { iq = "quote" } } })))
  end)

  t.it("rejects labels whose shape is wrong, naming the key", function()
    t.eq(true, problem("ib"):find("pantry.keytools.labels: expected table", 1, true) ~= nil)
    t.eq(true, problem({ o = "ib" }):find("pantry.keytools.labels.o: expected table", 1, true) ~= nil)
    t.eq(true, problem({ q = { ib = "block" } }):find("pantry.keytools.labels.q: expected modes", 1, true) ~= nil)
    t.eq(true, problem({ o = { ib = true } }):find("pantry.keytools.labels.o.ib: expected string", 1, true) ~= nil)
  end)
end)
