local complete = require("pantry.ansible.project.core.complete")
local doc = require("pantry.ansible.project.present.doc")
local evaluate = require("pantry.ansible.project.core.evaluate")
local health = require("pantry.ansible.project.present.health")
local hover = require("pantry.ansible.project.present.hover")
local jinja = require("pantry.ansible.project.core.jinja")
local inventory = require("pantry.ansible.project.core.inventory")
local lookup = require("pantry.ansible.project.core.lookup")
local messages = require("pantry.ansible.project.present.messages")
local outline = require("pantry.ansible.project.core.outline")
local outline_view = require("pantry.ansible.project.present.outline")
local rendered = require("pantry.ansible.project.present.preview")
local hosts_view = require("pantry.ansible.project.present.hosts")
local ssh = require("pantry.ansible.project.core.ssh")
local warnings = require("pantry.ansible.project.core.warnings")
local text = require("pantry.ansible.present.text")

local M = {}

M.new = function(deps)
  local part = { options = {}, defaults = {}, actions = {}, api = {} }
  local attached = {}
  local chosen = {}
  local terminals = {}
  local trusted = {}
  local keys = {}
  local pick_host

  local notify = function(message, level)
    deps.notify(text.clip(message, deps.width()), level or vim.log.levels.WARN)
  end

  local read = function(buf)
    if not deps.yaml() then
      return nil
    end
    local path = vim.api.nvim_buf_get_name(buf)
    return deps.indexes.read(deps.root(path)), path
  end

  local key_for = function(action)
    for lhs, name in pairs(keys) do
      if name == action then
        return lhs
      end
    end
    return ":Ansible " .. action
  end

  local trust = function(root, roles, go)
    if trusted[root] == "roles" or trusted[root] == (roles and "roles" or "plain") then
      return go()
    end
    if deps.confirm(messages.trust(roles)) then
      trusted[root] = roles and "roles" or "plain"
      go()
    end
  end

  local query_for = function(idx, context, host, expression)
    local names = {}
    for _, use in ipairs(jinja.uses(expression, false)) do
      names[use.name] = true
    end
    return {
      context = context,
      host = host,
      expression = expression,
      source = context.path and deps.files.lines(context.path) or {},
      roles = idx ~= nil and evaluate.needs_roles(idx.defs, names),
    }
  end

  local known = function(idx, path, row, name)
    local root, host = idx.project.root, chosen[idx.project.root]
    local query = host and query_for(idx, evaluate.context(idx, path, row), host, evaluate.braced(name))
    local result = query and deps.inspect.evaluated(root, query)
    return result and vim.tbl_extend("force", result, { host = host })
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

  local go = function(buf)
    local idx, path = read(buf)
    if not idx then
      return false
    end
    local targets, what = lookup.targets(idx, path, cursor())
    if #targets == 0 then
      return false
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
    return true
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
      local defs = lookup.definitions(idx, what.name)
      local result = known(idx, path, row, what.name)
      local runtime = lookup.runtime(idx, what.name)
      return hover.variable(root, what.name, defs, result, idx.encrypted, key_for("evaluate"), runtime)
    elseif what.kind == "hosts" then
      local matches = not idx.inventory.dynamic and inventory.match(idx.inventory, what.pattern) or nil
      return hover.hosts(what.pattern, matches, key_for("hosts"))
    end
  end

  local look = function(buf)
    local idx, path = read(buf)
    local row, col = cursor()
    local what = idx and lookup.at(idx, path, row, col)
    local lines = what and describe(idx, path, row, what)
    if not lines then
      return false
    end
    if #lines > 0 then
      deps.float.show(lines)
    end
    return true
  end

  part.lookups = { K = look, gf = go }

  local check = function(buf)
    if not deps.indexes.ready(deps.root(vim.api.nvim_buf_get_name(buf))) then
      return
    end
    local idx, path = read(buf)
    if idx then
      deps.diagnostics.show(buf, warnings.find(idx, path))
    end
  end

  part.attach = function(buf)
    if vim.b[buf].pantry_ansible_vault then
      return
    end
    attached[buf] = true
    if deps.yaml() then
      deps.indexes.warm(deps.root(vim.api.nvim_buf_get_name(buf)), function()
        if attached[buf] then
          check(buf)
        end
      end)
    end
    deps.omni.attach(buf)
  end

  part.detach = function(buf)
    attached[buf] = nil
    deps.diagnostics.clear(buf)
    deps.omni.detach(buf)
  end

  local offer = function(buf)
    local ready = attached[buf] and deps.indexes.ready(deps.root(vim.api.nvim_buf_get_name(buf)))
    local idx = ready and read(buf)
    if idx then
      local row, col = cursor()
      local listed = deps.ask.cached(idx.project.root, "inventory")
      local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      return complete.at(idx, lines, row, col, listed and listed.value)
    end
  end

  part.api.completions = function()
    return offer(vim.api.nvim_get_current_buf())
  end

  part.api.omnifunc = function(findstart, base)
    return deps.omni.complete(findstart, base, offer)
  end

  local evaluate_for_host = function(buf, expression)
    if vim.b[buf].pantry_ansible_vault then
      notify(messages.IN_VAULT)
      return
    end
    local path = vim.api.nvim_buf_get_name(buf)
    local root = deps.root(path)
    if not expression or vim.trim(expression) == "" then
      notify(messages.NO_EXPRESSION)
      return
    end
    local idx = read(buf)
    local row = cursor()
    local context = idx and evaluate.context(idx, path, row) or { dir = root }
    local braced = evaluate.braced(vim.trim(expression))
    pick_host(root, idx, "pick", function(host)
      local query = query_for(idx, context, host, braced)
      trust(root, query.roles, function()
        local lines = answer(function(done)
          deps.inspect.evaluate(root, query, function(result)
            done(vim.tbl_extend("force", result, { host = host }))
          end)
        end, function(result)
          return hover.evaluated(braced, result, idx and idx.encrypted)
        end)
        if #lines > 0 then
          deps.float.show(lines)
        end
      end)
    end, context.hosts)
  end

  part.actions.evaluate = {
    desc = "Evaluate the Jinja expression here for a host",
    modes = { "n", "x" },
    run = function(buf)
      local mode = vim.fn.mode()
      if mode:match("^[vV\22]") then
        local region = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = mode })
        vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
        evaluate_for_host(buf, table.concat(region, "\n"))
        return
      end
      local _, col = cursor()
      evaluate_for_host(buf, jinja.at(vim.api.nvim_get_current_line(), col + 1))
    end,
  }

  local reading = function(run)
    return function(buf)
      if vim.b[buf].pantry_ansible_vault then
        notify(messages.IN_VAULT)
        return
      end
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

  pick_host = function(root, idx, purpose, picked, pattern)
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
    trust(root, false, function()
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
        trust(root, false, function()
          local start = deps.terminal({ hosts_view.connecting(host) })
          local query = { context = { dir = root }, host = host, expression = ssh.EXPRESSION, source = {} }
          deps.inspect.evaluate(root, query, function(result)
            terminals[#terminals + 1] = start(ssh.argv(host, result.ok and result.value or nil))
          end)
        end)
      end)
    end,
  }

  part.actions.preview = {
    desc = "Render this template for a host, beside it",
    run = reading(function(idx, path, buf)
      if idx.kinds[path] ~= "template" then
        notify(messages.not_template(vim.fs.basename(path)))
        return
      end
      local root = idx.project.root
      local context = evaluate.context(idx, path, 0)
      local names = {}
      for _, use in ipairs(idx.uses) do
        names[use.name] = names[use.name] or use.path == path
      end
      pick_host(root, idx, "pick", function(host)
        local query = {
          context = context,
          host = host,
          expression = evaluate.template(path),
          source = {},
          roles = evaluate.needs_roles(idx.defs, names),
        }
        trust(root, query.roles, function()
          deps.inspect.evaluate(root, query, function(result)
            deps.beside.show(buf, rendered.name(root, path, host), rendered.target(path), rendered.lines(result, host))
          end)
        end)
      end, context.hosts)
    end),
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
        local root = deps.root(vim.api.nvim_buf_get_name(event.buf))
        deps.ask.forget(root)
        for buf in pairs(attached) do
          if deps.root(vim.api.nvim_buf_get_name(buf)) == root then
            check(buf)
          end
        end
      end,
    })
    vim.api.nvim_create_autocmd({ "TextChanged", "InsertLeave" }, {
      group = group,
      callback = function(event)
        if attached[event.buf] then
          deps.diagnostics.later(event.buf, check)
        end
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
    deps.beside.close()
    deps.files.forget()
    deps.indexes.forget()
    for _, job in ipairs(terminals) do
      vim.fn.jobstop(job)
    end
    terminals, chosen, trusted, keys = {}, {}, {}, {}
  end

  part.health = function(report)
    local line = health.parser(deps.yaml())
    report[line[1]](line[2])
  end

  return part
end

return M
