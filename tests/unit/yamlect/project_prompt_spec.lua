local t = require("test.testutil")

local function should_ask(facts)
  local eligible = { real_file = true, mode = "n", ui_attached = true, recording = false, state = "untrusted" }
  return require("pantry.yamlect.project_prompt").should_ask(vim.tbl_extend("force", eligible, facts))
end

t.describe("yamlect project trust prompt eligibility", function()
  t.it("asks on an untrusted real file in Normal mode with a UI", function()
    t.eq(true, should_ask({}))
  end)

  for _, case in ipairs({
    { "on a scratch buffer", { real_file = false } },
    { "in Insert mode", { mode = "i" } },
    { "without a UI", { ui_attached = false } },
    { "while recording a macro", { recording = true } },
    { "after asking about the root", { asked = true } },
    { "for trusted rules", { state = "trusted" } },
    { "for denied rules", { state = "denied" } },
    { "when trust cannot be checked", { state = "blocked" } },
    { "when no rules file exists", { state = "absent" } },
  }) do
    t.it("does not ask " .. case[1], function()
      t.eq(false, should_ask(case[2]))
    end)
  end
end)
