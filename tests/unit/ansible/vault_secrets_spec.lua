local t = require("test.testutil")
local eq = t.eq

local make_sut = function(answers, has_source, refuse)
  local asked = {}
  local secrets = require("pantry.ansible.vault.secrets").new({
    allow = function()
      return not refuse
    end,
    has_password_source = function()
      return has_source == true
    end,
    ask = function(prompt)
      asked[#asked + 1] = prompt
      return table.remove(answers, 1) or ""
    end,
  })
  return secrets, asked
end

t.describe("ansible vault secrets", function()
  t.it("in a folder the user does not trust, nothing is asked or run and the refusal is named", function()
    local secrets, asked = make_sut({ "one" }, false, true)

    eq({ { nil, { untrusted = true } }, {} }, { { secrets.source("/lab", "default") }, asked })
  end)

  t.it("without a password source, the password is asked once per project and vault ID", function()
    local secrets, asked = make_sut({ "one", "two", "three" })

    local sources = {
      secrets.source("/lab", "default"),
      secrets.source("/lab", "default"),
      secrets.source("/lab", "dev"),
      secrets.source("/home", "default"),
    }

    eq({
      { { password = "one" }, { password = "one" }, { password = "two" }, { password = "three" } },
      { "Vault password: ", "Vault password for dev: ", "Vault password: " },
    }, { sources, asked })
  end)

  t.it("a project with a password source is never asked, and Ansible finds the password", function()
    local secrets, asked = make_sut({ "one" }, true)

    local source = secrets.source("/lab", "default")

    eq({ {}, {} }, { source, asked })
  end)

  t.it("an empty answer gives no password and asks again next time", function()
    local secrets, asked = make_sut({ "", "one" })

    local sources = { secrets.source("/lab", "default"), secrets.source("/lab", "default") }

    eq({ { nil, { password = "one" } }, 2 }, { sources, #asked })
  end)

  t.it("a forgotten password is asked again, and clear forgets every password", function()
    local secrets, asked = make_sut({ "one", "two", "three", "four" })
    secrets.source("/lab", "default")
    secrets.source("/lab", "dev")

    secrets.forget("/lab", "default")
    local again = secrets.source("/lab", "default")
    secrets.clear()
    local cleared = secrets.source("/lab", "dev")

    eq({ { password = "three" }, { password = "four" }, 4 }, { again, cleared, #asked })
  end)

  t.it("a password to encrypt something new is typed twice, and two different answers give none", function()
    local secrets, asked = make_sut({ "one", "two", "one", "one" })

    local differ = { secrets.source("/lab", "default", true) }
    local same = { secrets.source("/lab", "default", true) }
    local known = { secrets.source("/lab", "default", true) }

    eq({
      { nil, { differ = true } },
      { { password = "one" } },
      { { password = "one" } },
      { "Vault password: ", "Repeat the vault password: ", "Vault password: ", "Repeat the vault password: " },
    }, { differ, same, known, asked })
  end)
end)
