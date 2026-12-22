local options_core = require("pantry.ansible.results.core.options")
local present = require("pantry.ansible.results.present.options")

local M = {}

M.new = function(deps)
  local form = {}

  form.open = function(target, options, chosen)
    local state = {
      kind = target.kind,
      name = target.name,
      source = target.source,
      options = vim.deepcopy(options),
      selected = 1,
    }
    local float = deps.float.open("options")
    local show, keys

    local fill_literals = function()
      local key = options_core.missing(state.options)
      while key do
        local value = deps.secret(present.literal(key))
        if not value then
          return false
        end
        for _, entry in ipairs(state.options.vars) do
          if entry.key == key then
            entry.value = value
          end
        end
        key = options_core.missing(state.options)
      end
      return true
    end

    local ready = function()
      if state.kind == "role" and #state.options.limit == 0 then
        deps.notify(present.no_hosts(), vim.log.levels.WARN)
        return false
      end
      for _, entry in ipairs(state.options.vars) do
        if entry.file and not deps.exists(target.root, entry.file) then
          deps.notify(present.no_file(entry.file), vim.log.levels.WARN)
          return false
        end
      end
      return fill_literals()
    end

    local edit = {
      hosts = function()
        deps.pick(float, {
          root = target.root,
          source = target.source,
          marked = state.options.limit,
          done = function(limit)
            state.options.limit = limit
            show()
          end,
          cancel = function()
            show()
          end,
        })
      end,
      tags = function()
        local answer = deps.ask(present.prompts.tags, table.concat(state.options.tags, ", "))
        if answer then
          state.options.tags = options_core.words(answer)
        end
        show()
      end,
      vars = function()
        local answer = deps.ask(present.prompts.vars, options_core.vars_text(state.options.vars))
        local entries, bad = options_core.parse_vars(answer or "")
        if bad then
          deps.notify(present.bad_var(bad), vim.log.levels.WARN)
        elseif answer then
          state.options.vars = entries
        end
        show()
      end,
      verbosity = function()
        state.options.verbosity = (state.options.verbosity + 1) % (options_core.MAX_VERBOSITY + 1)
        show()
      end,
      check = function()
        state.options.check = not state.options.check
        show()
      end,
    }

    local run = function()
      if not ready() then
        show()
        return
      end
      float.close()
      chosen(target, state.options)
    end

    keys = {
      j = function()
        state.selected = math.min(#present.FIELDS, state.selected + 1)
        show()
      end,
      k = function()
        state.selected = math.max(1, state.selected - 1)
        show()
      end,
      ["<CR>"] = function()
        edit[present.FIELDS[state.selected]]()
      end,
      R = run,
      q = function()
        float.close()
      end,
    }
    keys["<Down>"], keys["<Up>"] = keys.j, keys.k
    for index, field in ipairs(present.FIELDS) do
      keys[present.KEYS[field]] = function()
        state.selected = index
        edit[field]()
      end
    end

    show = function()
      local width, wide = deps.float.size()
      local lines, legend, title = present.lines(state, width, wide)
      float.show(lines, keys, present.HEAD + state.selected, legend, title)
    end

    show()
  end

  return form
end

return M
