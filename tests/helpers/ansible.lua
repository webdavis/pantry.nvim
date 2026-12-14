local t = require("test.testutil")
local n = require("tests.helpers").n

local M = {}

local UVX = { "uvx", "--from", "ansible-core", "ansible-playbook" }

local found

M.ansible = function()
  if found == nil then
    found = false
    if vim.fn.executable("ansible-playbook") == 1 then
      found = { "ansible-playbook" }
    elseif vim.fn.executable("uvx") == 1 then
      local version = vim.system(vim.list_extend(vim.deepcopy(UVX), { "--version" })):wait()
      found = version.code == 0 and UVX
    end
  end
  return found or nil
end

M.needs_ansible = function()
  t.skip(M.ansible() == nil, "Ansible is not installed: install ansible-core or uv to run this test")
end

local FAKE = vim.fn.fnamemodify("tests/helpers/ansible_playbook.lua", ":p")

-- A command that stands in for ansible-playbook. Each step is { event = ... }, an event of the callback to send,
-- or { gate = path }, which waits until that file exists.
M.fake = function(steps, code)
  return { vim.v.progpath, "--clean", "-l", FAKE, vim.json.encode({ steps = steps, code = code or 0 }) }
end

M.recap = function(failures)
  return { event = { event = "stats", hosts = { localhost = { failures = failures, unreachable = 0 } } } }
end

M.playbook = function(tasks, play)
  local lines = {
    "- name: " .. (play or "Scratch play"),
    "  hosts: localhost",
    "  connection: local",
    "  gather_facts: false",
    "  tasks:",
  }
  for _, line in ipairs(tasks) do
    lines[#lines + 1] = "    " .. line
  end
  return lines
end

M.project = function(files)
  local root = vim.fn.resolve(vim.fn.tempname())
  local all = vim.tbl_extend("keep", files, {
    ["ansible.cfg"] = { "[defaults]", "inventory = inventory.ini" },
    ["inventory.ini"] = {
      "[local]",
      "localhost ansible_connection=local ansible_python_interpreter=auto_silent",
    },
  })
  for name, lines in pairs(all) do
    local path = root .. "/" .. name
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    vim.fn.writefile(lines, path)
  end
  return root
end

-- Each test saves its runs in a folder of its own, so the Neovim of the test before, which saves its runs as it
-- quits, cannot add them to this test's runs.
M.setup = function(opts)
  n.exec_lua(
    [[
    local state, opts = ...
    vim.env.XDG_STATE_HOME = state
    _G.notices = {}
    vim.notify = function(message, level)
      table.insert(_G.notices, { message, level })
    end
    require("pantry").setup({ yamlect = {}, ansible = opts })
  ]],
    vim.fn.tempname(),
    vim.tbl_extend("keep", opts or {}, { command = M.ansible() })
  )
end

M.notices = function()
  return vim.tbl_map(function(notice)
    return notice[1]
  end, n.exec_lua("return _G.notices"))
end

M.wait_for = function(code, arg)
  local ready = n.exec_lua(("local arg = ...; return vim.wait(60000, function() %s end, 50)"):format(code), arg)
  if not ready then
    error("waited a minute for: " .. code .. "\nnotices: " .. vim.inspect(M.notices()), 2)
  end
end

M.wait_notice = function(pattern)
  M.wait_for(
    "return vim.iter(_G.notices):any(function(notice) return notice[1]:find(arg, 1, true) ~= nil end)",
    pattern
  )
end
return M
