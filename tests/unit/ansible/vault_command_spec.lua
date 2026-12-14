local t = require("test.testutil")
local command = require("pantry.ansible.vault.core.command")
local eq = t.eq

local SCRIPT = "/jar/vault/password"

t.describe("ansible vault command", function()
  t.it("encrypting under a vault ID the project does not name adds that ID with the project's password file", function()
    eq(
      { "encrypt", "--output", "-", "--encrypt-vault-id", "dev", "--vault-id", "dev@/p/pw.txt", "-" },
      command.encrypt("dev", nil, SCRIPT, "/p/pw.txt")
    )
  end)

  t.it("with a password file, ansible-vault reads stdin and writes stdout, and finds its own password", function()
    eq({
      { "decrypt", "--output", "-", "-" },
      { "encrypt", "--output", "-", "--encrypt-vault-id", "dev", "-" },
      { ANSIBLE_ASK_VAULT_PASS = "False" },
      "text",
    }, {
      command.decrypt("dev", nil, SCRIPT),
      command.encrypt("dev", nil, SCRIPT),
      command.env(nil),
      command.stdin(nil, "text"),
    })
  end)

  t.it(
    "with a password the jar holds, the script reads it from the first line of stdin, and no file is read",
    function()
      eq({
        { "decrypt", "--output", "-", "--vault-id", "default@" .. SCRIPT, "-" },
        { "encrypt", "--output", "-", "--encrypt-vault-id", "default", "--vault-id", "default@" .. SCRIPT, "-" },
        { ANSIBLE_ASK_VAULT_PASS = "False", ANSIBLE_VAULT_PASSWORD_FILE = "", ANSIBLE_VAULT_IDENTITY_LIST = "" },
        "pass\ntext",
      }, {
        command.decrypt("default", "pass", SCRIPT),
        command.encrypt("default", "pass", SCRIPT),
        command.env("pass"),
        command.stdin("pass", "text"),
      })
    end
  )

  t.it("a failed decrypt reads as a wrong password, and other failures keep the first error line", function()
    local wrong = "Warning: x\n[ERROR]: Failed to decrypt '-': Decryption failed (no vault secrets were found).\n"
    local other = "noise\n[ERROR]: Did not find a match for --encrypt-vault-id=dev\nmore\n"

    eq({
      { wrong = true },
      { reason = "ansible-vault said Did not find a match for --encrypt-vault-id=dev" },
      { reason = "ansible-vault said input is not vault encrypted data" },
      { reason = "ansible-vault failed" },
    }, {
      command.problem(wrong),
      command.problem(other),
      command.problem("ERROR! input is not vault encrypted data\n"),
      command.problem(""),
    })
  end)
end)
