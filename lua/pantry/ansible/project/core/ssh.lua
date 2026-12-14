local M = {}

M.EXPRESSION = "{{ [ansible_host | default(inventory_hostname), ansible_user | default(''), "
  .. "ansible_port | default(''), ansible_ssh_private_key_file | default('')] }}"

local given = function(value)
  return value ~= nil and value ~= vim.NIL and tostring(value) ~= ""
end

M.argv = function(host, reach)
  local address, user, port, key = host, nil, nil, nil
  if type(reach) == "table" then
    address = given(reach[1]) and tostring(reach[1]) or host
    user, port, key = reach[2], reach[3], reach[4]
  end
  local argv = { "ssh" }
  if given(port) then
    vim.list_extend(argv, { "-p", tostring(port) })
  end
  if given(key) then
    vim.list_extend(argv, { "-i", tostring(key) })
  end
  argv[#argv + 1] = given(user) and (tostring(user) .. "@" .. address) or address
  return argv
end

return M
