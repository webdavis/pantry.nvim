local t = require("test.testutil")
local diff = require("pantry.ansible.vault.core.diff")
local eq = t.eq

t.describe("ansible vault diff", function()
  t.it("puts the two sides side by side from 80 columns, and one above the other below that", function()
    eq({ "vertical", "vertical", "horizontal" }, { diff.split(160), diff.split(80), diff.split(79) })
  end)

  t.it("diffs only with Neovim's internal diff, which writes nothing to disk", function()
    eq({ true, true, false, false }, {
      diff.internal("internal,filler,closeoff", ""),
      diff.internal("filler,internal", ""),
      diff.internal("filler,closeoff", ""),
      diff.internal("internal,filler", "MyDiff()"),
    })
  end)

  t.it("names the committed side with HEAD and the other side with the vault's path", function()
    eq(
      { "ansible-vault://HEAD:group_vars/all/vault.yml", "ansible-vault://group_vars/all/vault.yml" },
      diff.names("group_vars/all/vault.yml")
    )
  end)

  t.it("labels the committed side HEAD and the other side the working copy", function()
    eq(
      { "HEAD · group_vars/all/vault.yml", "working copy · group_vars/all/vault.yml" },
      diff.labels("group_vars/all/vault.yml")
    )
  end)
end)
