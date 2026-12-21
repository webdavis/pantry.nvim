local ansible = require("tests.helpers.ansible")
local n = require("tests.helpers").n

local M = {}

M.PASSWORD = "scratch-pass"

M.VAULTS = {
  default = {
    "$ANSIBLE_VAULT;1.1;AES256",
    "39313762663139613533646631656332643838346433316235393063386639646163663339633539",
    "3636313762343039663231336465333833613962646437300a623738366431373730396266396661",
    "31646164323138643337373438393564666534343761363836353233653565333331336135363665",
    "6564316132373239640a353433303366653639623637626339643235626635653461373930386531",
    "33663462666562376365376235393939653433643137613233393230396334663932353463366131",
    "35326434326132613337313039663937326538336134366539376137313264306134333139353365",
    "65373962316435363630666366323663626336616436366561303163616563363030323032343038",
    "34616333346133636163",
  },
  dev = {
    "$ANSIBLE_VAULT;1.2;AES256;dev",
    "64326334323938633038633839643234333338383539383965633037643936626165643136346464",
    "6361616333353365666237333933383138623333663365310a633532386565626538646231383766",
    "33656337366366343239623037313139633336643434343562623933353639393361326661386565",
    "3062306435373630320a396135623338643762613131336634626565646332333939346632363936",
    "64653338393230356564613863646465373365363661323136663932663332386439656161386663",
    "6361346236326364333331626238666165373230393535366336",
  },
  inline = {
    "$ANSIBLE_VAULT;1.1;AES256",
    "37393634323466636334363632616139326532356531356164386537313036333961633861626535",
    "6235333662306165393866303432643835353563666433370a353337613130343062306334626566",
    "31653434323339383836353261666331363239643465323337316461626334353934646332626363",
    "6363643331666566390a343061373562653366386434333137313830316433303165666465343138",
    "39613565653163646439386162636165316435333337316432306139353734316632",
  },
  old = {
    "$ANSIBLE_VAULT;1.1;AES256",
    "37663037613638343766356636626263616633343564336264636161363433643939353332383939",
    "6533656433613761313336303065383866373436643539350a636637666239303262323737376536",
    "66376534623236343239666130333964636234373935653236653863353662326565353332353734",
    "6566353862353636300a353534363234633664363938333135616135643965623735313461633466",
    "30383830363634643930376538656566343464366561616362373238643262373133383663386339",
    "6435303761373036356634303463663833333638313363626364",
  },
}

M.SECRETS = {
  default = { "vault_db_password: MARKER-db-7f3a", "vault_api_token: MARKER-api-91c2" },
  dev = { "vault_db_password: MARKER-dev-2b8e" },
  inline = "MARKER-inline-55",
  old = { "vault_db_password: MARKER-old-c4d1" },
}

M.MARKER = "MARKER-"

M.program = function()
  local found = vim.deepcopy(ansible.needs_ansible())
  found[#found] = "ansible-vault"
  return found
end

M.needs_ansible = ansible.needs_ansible

local PASSWORD_SOURCES = {
  file = { "vault_password_file = pw.txt" },
  identity = { "vault_identity_list = dev@pw.txt" },
  identities = { "vault_identity_list = dev@pw.txt, prod@pw.txt" },
  none = {},
}

M.project = function(files, opts)
  opts = opts or {}
  local all = vim.tbl_extend("keep", files, {
    ["ansible.cfg"] = vim.list_extend({ "[defaults]" }, PASSWORD_SOURCES[opts.password or "file"]),
    ["pw.txt"] = { M.PASSWORD },
  })
  local root = ansible.project(all)
  local shim = root .. "/.venv/bin/ansible-vault"
  vim.fn.mkdir(vim.fs.dirname(shim), "p")
  local program = table.concat(vim.tbl_map(vim.fn.shellescape, M.program()), " ")
  -- An editor with its own XDG folders still finds the Ansible that uv has cached.
  local cache = vim.fn.executable("uv") == 1 and vim.trim(vim.fn.system({ "uv", "cache", "dir" })) or ""
  local env = cache ~= "" and ("export UV_CACHE_DIR=" .. vim.fn.shellescape(cache)) or ""
  vim.fn.writefile({ "#!/bin/sh", env, opts.before or "", "exec " .. program .. ' "$@"' }, shim)
  vim.fn.setfperm(shim, "rwxr-xr-x")
  return root
end

M.commit = function(root)
  local identity = { "-c", "user.name=Test", "-c", "user.email=test@example.invalid", "-c", "commit.gpgsign=false" }
  for _, args in ipairs({ { "init", "--quiet" }, { "add", "." }, { "commit", "--quiet", "-m", "scratch" } }) do
    local command = vim.list_extend(vim.list_extend({ "git", "-C", root }, identity), args)
    local result = vim.system(command):wait()
    assert(result.code == 0, table.concat(command, " ") .. " failed: " .. tostring(result.stderr))
  end
end

M.decrypt = function(path)
  local password = vim.fs.root(path, "ansible.cfg") .. "/pw.txt"
  local argv = vim.list_extend(M.program(), { "decrypt", "--output", "-", "--vault-password-file", password, path })
  local result = vim.system(argv, { text = true }):wait()
  return vim.split(result.stdout, "\n", { trimempty = true })
end

M.decrypt_text = function(root, lines)
  local path = root .. "/.check.vault"
  vim.fn.writefile(lines, path)
  local plain = M.decrypt(path)
  vim.uv.fs_unlink(path)
  return plain
end

M.header = function(path)
  return vim.fn.readfile(path, "", 1)[1]
end

local holds = function(path, text)
  local file = io.open(path, "rb")
  local found = file and file:read("*a"):find(text, 1, true) ~= nil
  if file then
    file:close()
  end
  return found
end

M.files_holding = function(text, places)
  local found = {}
  for _, place in ipairs(places) do
    local paths = { place }
    if vim.fn.isdirectory(place) == 1 then
      paths = {}
      for name, kind in vim.fs.dir(place, { depth = math.huge }) do
        if kind == "file" then
          paths[#paths + 1] = place .. "/" .. name
        end
      end
    end
    vim.list_extend(
      found,
      vim.tbl_filter(function(path)
        return holds(path, text)
      end, paths)
    )
  end
  return found
end

M.child_places = function(root)
  return {
    root,
    n.fn.stdpath("state"),
    n.fn.stdpath("data"),
    n.fn.stdpath("cache"),
    vim.fs.dirname(n.fn.tempname()),
    n.fn.getenv("NVIM_LOG_FILE"),
  }
end

M.editor_in = function(root)
  local home = root .. "/.editor"
  local env = { TMPDIR = home .. "/tmp" }
  for _, kind in ipairs({ "state", "data", "cache", "config" }) do
    env["XDG_" .. kind:upper() .. "_HOME"] = home .. "/" .. kind
  end
  vim.fn.mkdir(env.TMPDIR, "p")
  local socket = n.new_pipename()
  local process = vim.system({
    vim.v.progpath,
    "--clean",
    "--headless",
    "--listen",
    socket,
    "-u",
    "scripts/minimal_init.lua",
    "-c",
    ("lua require('pantry').setup({ yamlect = {}, ansible = { trusted_folders = { %q } } })"):format(root),
  }, { env = env })
  local channel
  vim.wait(10000, function()
    local connected, id = pcall(vim.fn.sockconnect, "pipe", socket, { rpc = true })
    channel = connected and id or nil
    return channel ~= nil
  end, 50)
  return {
    command = function(command)
      vim.rpcrequest(channel, "nvim_command", command)
    end,
    kill = function()
      vim.uv.kill(process.pid, "sigkill")
      process:wait()
    end,
  }
end

M.wait_for_prompt = function()
  local asked = vim.wait(30000, function()
    return n.fn.getcmdtype():match("^[@-]$") ~= nil
  end, 20)
  assert(asked, "waited for a prompt")
end

M.wait_decrypted = function(path)
  ansible.wait_for(
    "return vim.b.pantry_ansible_vault == true and vim.fn.resolve(vim.api.nvim_buf_get_name(0)) == vim.fn.resolve(arg)",
    path
  )
end

M.inline = function(key, indent)
  indent = indent or ""
  local lines = { indent .. key .. ": !vault |" }
  for _, line in ipairs(M.VAULTS.inline) do
    lines[#lines + 1] = indent .. "  " .. line
  end
  return lines
end

M.floats = function()
  return n.exec_lua([[
    local found = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        found[#found + 1] = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
      end
    end
    return found
  ]])
end

M.wait_float = function()
  ansible.wait_for([[
    return vim.iter(vim.api.nvim_list_wins()):any(function(win)
      return vim.api.nvim_win_get_config(win).relative ~= ""
    end)
  ]])
end

M.leaks = function(text)
  return n.exec_lua(
    [[
    local found = {}
    if vim.api.nvim_exec2("messages", { output = true }).output:find(..., 1, true) then
      found[#found + 1] = "messages"
    end
    for _, name in ipairs({ "errmsg", "warningmsg", "statusmsg" }) do
      if vim.v[name]:find(..., 1, true) then
        found[#found + 1] = "v:" .. name
      end
    end
    if vim.inspect(vim.fn.getjumplist()):find(..., 1, true) then
      found[#found + 1] = "jumps"
    end
    for name in ('"0123456789-abcdefghijklmnopqrstuvwxyz:/.'):gmatch(".") do
      if vim.fn.getreg(name):find(..., 1, true) then
        found[#found + 1] = "register " .. name
      end
    end
    for _, notice in ipairs(_G.notices or {}) do
      if notice[1]:find(..., 1, true) then
        found[#found + 1] = "notice"
      end
    end
    return found
  ]],
    text or M.MARKER
  )
end

M.wait_notice = ansible.wait_notice
M.wait_for = ansible.wait_for

-- Every scratch project is in this folder. The vault tests trust it unless they set trusted_folders.
M.SCRATCH = vim.fs.dirname(vim.fn.resolve(vim.fn.tempname()))

M.setup = function(opts)
  ansible.setup(vim.tbl_extend("keep", opts or {}, { trusted_folders = { M.SCRATCH } }))
end

M.notices = ansible.notices

M.lines = function()
  return n.api.nvim_buf_get_lines(0, 0, -1, false)
end

return M
