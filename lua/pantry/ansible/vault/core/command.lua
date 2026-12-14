local M = {}

local with_password = function(args, label, password, script)
  if password then
    vim.list_extend(args, { "--vault-id", label .. "@" .. script })
  end
  return args
end

M.decrypt = function(label, password, script)
  local args = with_password({ "decrypt", "--output", "-" }, label, password, script)
  args[#args + 1] = "-"
  return args
end

M.encrypt = function(label, password, script, file)
  local args = with_password({ "encrypt", "--output", "-", "--encrypt-vault-id", label }, label, password, script)
  if file then
    vim.list_extend(args, { "--vault-id", label .. "@" .. file })
  end
  args[#args + 1] = "-"
  return args
end

M.env = function(password)
  local env = { ANSIBLE_ASK_VAULT_PASS = "False" }
  if password then
    env.ANSIBLE_VAULT_PASSWORD_FILE = ""
    env.ANSIBLE_VAULT_IDENTITY_LIST = ""
  end
  return env
end

M.stdin = function(password, input)
  return password and password .. "\n" .. input or input
end

M.problem = function(stderr)
  if stderr:find("Decryption failed", 1, true) then
    return { wrong = true }
  end
  local said = stderr:match("%[ERROR%]: ([^\n]+)") or stderr:match("ERROR! ([^\n]+)")
  return { reason = said and "ansible-vault said " .. said or "ansible-vault failed" }
end

return M
