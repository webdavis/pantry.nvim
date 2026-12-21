local M = {}

local because = function(problem)
  if problem.wrong then
    return "wrong vault password"
  elseif problem.none then
    return "no vault password"
  elseif problem.differ then
    return "the two passwords differ"
  elseif problem.line_break then
    return "a vault password cannot contain a line break"
  elseif problem.untrusted then
    return "the folder is not trusted, so its ansible-vault did not run. :Ansible trust allows it"
  end
  return problem.reason
end

M.not_opened = function(name, problem)
  return ("ansible: %s stays encrypted: %s"):format(name, because(problem))
end

M.untrusted_file = function(name)
  return ("ansible: %s stays encrypted, as its folder is not trusted. :Ansible trust lets the jar run its programs, then :edit decrypts it."):format(
    name
  )
end

M.untrusted_key = function(key)
  return ("ansible: %s decrypts nothing, as the folder is not trusted. :Ansible trust lets the jar run its programs."):format(
    key
  )
end

M.not_saved = function(name, problem)
  return ("ansible: %s is not saved, the file is unchanged: %s"):format(name, because(problem))
end

M.no_append = function()
  return "ansible: a vault is not appended to another file."
end

M.ask = function(label)
  return label == "default" and "Vault password: " or ("Vault password for %s: "):format(label)
end

M.ask_new = function(label)
  return label == "default" and "New vault password: " or ("New vault password for %s: "):format(label)
end

M.ask_again = function()
  return "Repeat the vault password: "
end

M.no_plain = function()
  return "ansible: no plain one-line value under the cursor."
end

M.no_definition = function(name)
  return ("ansible: no vault of the project defines %s."):format(name or "the vault_ variable under the cursor")
end

M.vault_only = function(key)
  local does = key == "gf" and "follows only vault_ variables" or "describes only vault_ variables and !vault values"
  return ("ansible: in a decrypted vault, %s %s."):format(key, does)
end

M.handed_nowhere = function(key)
  return ("ansible: in a decrypted vault, %s hands no text to another program."):format(key)
end

M.defined_in = function(name, path, row)
  return ("%s is in the vault %s:%d"):format(name, path, row)
end

M.holds_part = function(name)
  return ("ansible: %s holds only the lines last written to it, so it is not saved. :w! writes all of it."):format(name)
end

M.read_only = function(name, label)
  return ("ansible: %s opens read-only: the project names no password for the vault ID %s, so it cannot be saved."):format(
    name,
    label
  )
end

M.changed_on_disk = function(name)
  return ("ansible: %s changed on disk since it was read, so it is not saved. :w! saves over it."):format(name)
end

M.not_committed = function(name)
  return ("ansible: %s has no committed version to compare with."):format(name)
end

M.external_diff = function()
  return "ansible: a vault diff needs Neovim's internal diff: add internal to 'diffopt', leave 'diffexpr' empty."
end

M.no_vault_here = function()
  return "ansible: this is not a decrypted vault."
end

M.diff_not_written = function()
  return "ansible: a vault diff is not written to a file."
end

M.nothing_in_diff = function()
  return "ansible: gf and K do nothing in a vault diff."
end

M.not_encrypted = function(name)
  return ("%s is named like a vault but is not encrypted. :Ansible vault encrypt encrypts it."):format(name)
end

M.unknown_id = function(picked, labels)
  return ("ansible: no vault ID %s. The vault IDs are %s."):format(picked, table.concat(labels, ", "))
end

M.ask_id = function(labels)
  return ("Vault ID (%s): "):format(table.concat(labels, ", "))
end

M.encrypted = function(name, label)
  return ("ansible: %s is encrypted with the vault ID %s."):format(name, label)
end

M.not_plain_file = function()
  return "ansible: this is not a plain file of an Ansible project."
end

M.decrypt_question = function(name)
  return ("%s will be plain text on disk. Decrypt it?"):format(name)
end

M.not_rekeyed = function(name, problem)
  return ("ansible: %s keeps its old password: %s"):format(name, because(problem))
end

M.rekeyed = function(name, from_source)
  local also = from_source and " Put it in the project's password source too." or ""
  return ("ansible: %s has its new password.%s"):format(name, also)
end

M.dropped = function(names)
  local several = #names > 1
  return ("ansible: closed the decrypted %s; %s unsaved changes are lost."):format(
    table.concat(names, ", "),
    several and "their" or "its"
  )
end

M.no_value = function()
  return "ansible: no !vault value under the cursor."
end

M.value_kept = function(key, problem)
  return ("ansible: %s keeps its old value: %s"):format(key, because(problem))
end

M.value_moved = function(key)
  return ("ansible: %s moved or changed while you edited it, so it keeps its old value."):format(key)
end

M.value_not_written = function()
  return "ansible: a decrypted value is not written to a file."
end

return M
