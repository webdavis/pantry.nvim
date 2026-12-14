local t = require("test.testutil")
local complete = require("pantry.ansible.core.complete")
local eq = t.eq

local NAMES = { "run", "vault decrypt", "vault diff", "vault edit" }

t.describe("ansible command completion", function()
  t.it("completes the first word of every action", function()
    eq({ "run", "vault" }, complete.words(NAMES, ""))
  end)

  t.it("completes the second word of a two-word action", function()
    eq({ "decrypt", "diff" }, complete.words(NAMES, "vault d"))
  end)

  t.it("completes nothing after a word no action starts with", function()
    eq({}, complete.words(NAMES, "run d"))
  end)
end)
