return function(lines)
  if lines[1] and vim.startswith(lines[1], "$ANSIBLE_VAULT;") then
    return "ansible.vars"
  end
end
