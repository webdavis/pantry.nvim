local M = {}

M.lines = function(facts)
  if not facts.root then
    return { { "info", "vault: no ansible.cfg above the working folder, so no vault is checked." } }
  end
  local runs = ("vault: %s runs %s"):format(facts.root, table.concat(facts.argv, " "))
  local password = facts.password and { "ok", ("vault: %s names a vault password source"):format(facts.root) }
    or {
      "info",
      ("vault: %s names no vault password source, so the jar asks for the password, hidden."):format(facts.root),
    }
  return {
    facts.found and { "ok", runs } or { "warn", runs .. ", which is not installed. Vaults stay encrypted." },
    password,
  }
end

return M
