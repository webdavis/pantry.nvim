local Screen = require("test.functional.ui.screen")
local t = require("test.testutil")
local n = require("tests.helpers").n

local M = {}

-- The jar asks its question only of an editor that shows it, so a test that answers it attaches a screen.
M.ui = function(width)
  return Screen.new(width or 100, 30, nil, n.get_session())
end

M.question = function(root)
  return ("ansible: %s is not a trusted folder. Let the jar run its programs, inventory, plugins and vault password script? [y/N] "):format(
    n.fn.fnamemodify(root, ":~")
  )
end

-- Runs take Ansible from uv's cache only, so that no run waits on the network.
local UVX = { "uvx", "--offline", "--from", "ansible-core", "ansible-playbook" }
local FETCH_SECONDS = 20

local answers = function(argv, seconds)
  return vim.system(vim.list_extend(vim.deepcopy(argv), { "--version" })):wait(seconds * 1000).code == 0
end

local find_ansible = function()
  if vim.fn.executable("ansible-playbook") == 1 then
    return { "ansible-playbook" }
  elseif vim.fn.executable("uvx") == 0 then
    return nil, "Ansible is not installed: install ansible-core or uv to run this test"
  elseif answers(UVX, 10) or answers({ "uvx", "--from", "ansible-core", "ansible-playbook" }, FETCH_SECONDS) then
    return UVX
  end
  return nil, "uv could not fetch ansible-core in time: run uvx --from ansible-core ansible-playbook --version once"
end

local ansible

-- Gives the command that runs a real ansible-playbook, or skips the test when there is none.
M.needs_ansible = function()
  ansible = ansible or { find_ansible() }
  t.skip(ansible[1] == nil, ansible[2])
  return ansible[1]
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
    opts or {}
  )
end

M.notices = function()
  return vim.tbl_map(function(notice)
    return notice[1]
  end, n.exec_lua("return _G.notices"))
end

M.wait_for = function(code, arg)
  local ready = n.exec_lua(("local arg = ...; return vim.wait(30000, function() %s end, 50)"):format(code), arg)
  if not ready then
    error("waited 30 seconds for: " .. code .. "\nnotices: " .. vim.inspect(M.notices()), 2)
  end
end

M.wait_notice = function(pattern)
  M.wait_for(
    "return vim.iter(_G.notices):any(function(notice) return notice[1]:find(arg, 1, true) ~= nil end)",
    pattern
  )
end
return M
