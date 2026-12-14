local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local open_changed = function()
  local root = v.project({ ["vault.yml"] = v.VAULTS.default })
  v.setup()
  n.command("edit " .. root .. "/vault.yml")
  v.wait_decrypted(root .. "/vault.yml")
  n.api.nvim_buf_set_lines(0, -1, -1, false, { "extra: MARKER-typed-90" })
  return root
end

t.describe("ansible vault history", function()
  Helpers.new_child()

  t.it(":mksession and :mkview store no decrypted text", function()
    v.needs_ansible()
    local root = open_changed()
    n.command("set sessionoptions+=localoptions,globals viewoptions+=localoptions")
    n.command("normal! zfj")

    n.command("mksession " .. root .. "/session.vim")
    n.command("mkview " .. root .. "/view.vim")

    eq({}, v.files_holding(v.MARKER, v.child_places(root)))
  end)

  t.it(":earlier and undo go back to the decrypted text, never to the encrypted one", function()
    v.needs_ansible()
    open_changed()

    n.command("silent earlier 100f")
    local earlier = v.lines()
    n.command("silent! undo")

    eq({ v.SECRETS.default, v.SECRETS.default, {} }, { earlier, v.lines(), v.leaks() })
  end)
end)
