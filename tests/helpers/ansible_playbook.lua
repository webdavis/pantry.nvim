-- Stands in for ansible-playbook: it sends each event of the plan to the ansible jar, waits wherever the plan
-- names a file until that file exists, and exits with the plan's code.
local plan = vim.json.decode(arg[1])

local feed = assert(vim.uv.new_pipe(false))
local connected
feed:connect(assert(os.getenv("PANTRY_ANSIBLE_SOCKET")), function(problem)
  connected = problem == nil
end)
assert(vim.wait(5000, function()
  return connected ~= nil
end) and connected, "could not reach the ansible jar")

local sending = 0
for _, step in ipairs(plan.steps) do
  if step.gate then
    vim.wait(30000, function()
      return vim.uv.fs_stat(step.gate) ~= nil
    end, 20)
  else
    sending = sending + 1
    feed:write(vim.json.encode(step.event) .. "\n", function()
      sending = sending - 1
    end)
  end
end
vim.wait(5000, function()
  return sending == 0
end)
feed:close()
os.exit(plan.code)
