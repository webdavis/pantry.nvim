local doc = require("pantry.ansible.project.present.doc")
local hover = require("pantry.ansible.project.present.hover")
local index = require("pantry.ansible.project.core.index")
local inventory = require("pantry.ansible.project.core.inventory")
local lookup = require("pantry.ansible.project.core.lookup")
local messages = require("pantry.ansible.project.present.messages")
local outline = require("pantry.ansible.project.core.outline")
local outline_view = require("pantry.ansible.project.present.outline")
local hosts_view = require("pantry.ansible.project.present.hosts")
local ssh = require("pantry.ansible.project.core.ssh")
local text = require("pantry.ansible.present.text")

local M = {}

M.new = function(deps)
  local part = { options = {}, defaults = {}, actions = {}, api = {} }
  local attached = {}
  local chosen = {}
  local terminals = {}
  local trusted = {}
  local keys = {}

  local notify = function(message, level)
    deps.notify(text.clip(message, deps.width()), level or vim.log.levels.WARN)
  end

  local read = function(buf)
    if not deps.yaml() then
      return nil
    end
    local path = vim.api.nvim_buf_get_name(buf)
    return index.build(deps.files.describe(deps.root(path))), path
  end

  local key_for = function(action)
    for lhs, name in pairs(keys) do
      if name == action then
        return lhs
      end
    end
    return ":Ansible " .. action
  end

  local trust = function(root, go)
    if trusted[root] then
      return go()
    end
    if deps.confirm(messages.TRUST) then
      trusted[root] = true
      go()
    end
  end

  local cursor = function()
    local position = vim.api.nvim_win_get_cursor(0)
    return position[1] - 1, position[2]
  end

  local open = function(target)
    local opened, problem = pcall(vim.cmd.edit, vim.fn.fnameescape(target.path))
    if not opened then
      notify(problem, vim.log.levels.ERROR)
      return
    end
    pcall(vim.api.nvim_win_set_cursor, 0, { target.row + 1, target.col })
  end

  local to_quickfix = function(title, targets, text_of)
    local items = vim.tbl_map(function(target)
      return { filename = target.path, lnum = target.row + 1, col = target.col + 1, text = text_of(target) }
    end, targets)
    vim.fn.setqflist({}, " ", { title = title, items = items })
    vim.cmd("botright copen")
  end

  local go = function(buf, fallback)
    local idx, path = read(buf)
    if not idx then
      return fallback()
    end
    local targets, what = lookup.targets(idx, path, cursor())
    if #targets == 0 then
      return fallback()
    end
    local found = vim.tbl_filter(function(target)
      return target.missing == nil
    end, targets)
    if #found == 0 then
      notify(messages.missing(targets[1]))
    elseif #found == 1 then
      open(found[1])
    else
      to_quickfix(messages.list_title(what), found, messages.target_text)
    end
  end

  local answer = function(start, format)
    local shown, early
    start(function(result)
      if shown then
        deps.float.replace(shown, format(result))
      else
        early = format(result)
      end
    end)
    if early then
      return early
    end
    shown = deps.float.show(format(nil))
    return {}
  end

  local docs = function(root, what)
    return answer(function(done)
      deps.inspect.docs(root, what, done)
    end, function(result)
      if not result then
        return doc.loading(what.name)
      end
      return result.ok and doc[what.kind](what.name, result.value) or doc.failed(what.name, result.problem)
    end)
  end

  local preview = function(path)
    if vim.fn.isdirectory(path) == 1 then
      return { directory = true, lines = {} }
    end
    local ok, lines = pcall(vim.fn.readfile, path, "", 11)
    return { lines = ok and lines or {} }
  end

  local describe = function(idx, path, row, what)
    local root = idx.project.root
    if what.kind == "file" then
      return hover.file(root, what.ref, what.ref.found and preview(what.ref.found))
    elseif what.kind == "role" then
      return hover.role(root, what.ref, what.ref.found and lookup.role_info(idx, what.ref.found))
    elseif what.kind == "handler" then
      return hover.handlers(root, what.name, lookup.handlers(idx, what.name), deps.files.lines)
    elseif what.kind == "module" or what.kind == "keyword" then
      return docs(root, what)
    elseif what.kind == "variable" then
      return hover.variable(root, what.name, lookup.definitions(idx, what.name))
    elseif what.kind == "hosts" then
      local matches = not idx.inventory.dynamic and inventory.match(idx.inventory, what.pattern) or nil
      return hover.hosts(what.pattern, matches, key_for("hosts"))
    end
  end

  local look = function(buf, fallback)
    local idx, path = read(buf)
    local row, col = cursor()
    local what = idx and lookup.at(idx, path, row, col)
    local lines = what and describe(idx, path, row, what)
    if not lines then
      return fallback()
    end
    if #lines > 0 then
      deps.float.show(lines)
    end
  end

  local fallback = function(buf, previous, lhs)
    return function()
      if previous.callback then
        previous.callback()
      elseif previous.rhs then
        vim.api.nvim_feedkeys(vim.keycode(previous.rhs), previous.noremap == 1 and "n" or "m", false)
      elseif lhs == "K" and #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/hover" }) > 0 then
        vim.lsp.buf.hover()
      else
        local ran, problem = pcall(vim.cmd.normal, { vim.v.count1 .. lhs, bang = true })
        if not ran then
          notify(problem:gsub("^Vim:", ""), vim.log.levels.ERROR)
        end
      end
    end
  end

  local map = function(keymaps, buf, lhs, run, desc)
    local previous = vim.api.nvim_buf_call(buf, function()
      return vim.fn.maparg(lhs, "n", false, true)
    end)
    keymaps.map("n", lhs, function()
      run(buf, fallback(buf, previous, lhs))
    end, { buffer = buf, desc = "ansible: " .. desc })
  end

  part.attach = function(buf)
    local keymaps = deps.keys.new()
    map(keymaps, buf, "gf", go, "Go to the file, role, handler or variable on this line")
    map(keymaps, buf, "K", look, "Describe the file, role, handler, module or variable here")
    attached[buf] = keymaps
  end

  part.detach = function(buf)
    if attached[buf] then
      attached[buf].unmap()
      attached[buf] = nil
    end
  end

  local reading = function(run)
    return function(buf)
      local idx, path = read(buf)
      if not idx then
        notify(messages.NO_YAML)
        return
      end
      run(idx, path, buf)
    end
  end

  part.actions.uses = {
    desc = "List the uses of the role, handler, variable or template here",
    run = reading(function(idx, path)
      local what = lookup.subject(idx, path, cursor())
      if not what then
        notify(messages.NOTHING_TO_FIND)
        return
      end
      local uses = lookup.uses(idx, what)
      if #uses == 0 then
        notify(messages.no_uses(what))
        return
      end
      to_quickfix(messages.uses_title(what), uses, function(use)
        return vim.trim(deps.files.lines(use.path)[use.row + 1] or "")
      end)
    end),
  }

  part.actions.outline = {
    desc = "Show the tasks the playbook runs, across its static imports",
    run = reading(function(idx, path)
      local rows = outline.rows(idx, path)
      deps.list.open({
        view = function(width)
          return outline_view.view(vim.fs.basename(path), rows, width)
        end,
        keys = {
          ["<CR>"] = function(row)
            if row and row.kind == "automatic" then
              notify(outline_view.NO_SOURCE)
            elseif row and row.path and row.row then
              deps.list.close()
              open({ path = row.path, row = row.row, col = 0 })
            end
          end,
        },
      })
    end),
  }

  local pick_host = function(root, idx, purpose, picked, pattern)
    local token, early, waiting = {}, nil, true
    local show = function(answer)
      local position
      if answer and answer.ok then
        local offered
        offered, position = inventory.offer(answer.value, pattern, chosen[root])
        answer = { ok = true, value = offered }
      end
      deps.list.open({
        token = token,
        cursor = position,
        view = function(width)
          return hosts_view.view(answer, width, purpose)
        end,
        keys = {
          ["<CR>"] = function(host)
            if host then
              deps.list.close()
              chosen[root] = host
              vim.schedule(function()
                picked(host)
              end)
            end
          end,
        },
      })
    end
    if idx and not idx.inventory.dynamic then
      show({ ok = true, value = idx.inventory })
      return
    end
    trust(root, function()
      deps.inspect.inventory(root, function(answer)
        if waiting then
          early = answer
        elseif deps.list.showing(token) then
          show(answer)
        end
      end)
      waiting = false
      show(early)
    end)
  end

  part.actions.hosts = {
    desc = "Pick a host of the inventory and open an ssh terminal to it",
    run = function(buf)
      local root = deps.root(vim.api.nvim_buf_get_name(buf))
      pick_host(root, read(buf), "ssh", function(host)
        trust(root, function()
          local start = deps.terminal({ hosts_view.connecting(host) })
          local query = { context = { dir = root }, host = host, expression = ssh.EXPRESSION, source = {} }
          deps.inspect.evaluate(root, query, function(result)
            terminals[#terminals + 1] = start(ssh.argv(host, result.ok and result.value or nil))
          end)
        end)
      end)
    end,
  }

  part.validate = function() end

  local group

  part.setup = function(config)
    keys = config.keys or {}
    deps.sweep()
    group = vim.api.nvim_create_augroup("pantry.ansible.project", {})
    vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = deps.ask.stop })
    vim.api.nvim_create_autocmd("BufWritePost", {
      group = group,
      callback = function(event)
        deps.ask.forget(deps.root(vim.api.nvim_buf_get_name(event.buf)))
      end,
    })
  end

  part.disable = function()
    if group then
      vim.api.nvim_del_augroup_by_id(group)
      group = nil
    end
    for buf in pairs(attached) do
      part.detach(buf)
    end
    deps.ask.stop()
    deps.list.close()
    deps.files.forget()
    for _, job in ipairs(terminals) do
      vim.fn.jobstop(job)
    end
    terminals, chosen, trusted, keys = {}, {}, {}, {}
  end

  part.health = function() end

  return part
end

return M
