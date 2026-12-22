local inventory = require("pantry.ansible.results.core.inventory")
local present = require("pantry.ansible.results.present.hosts")

local M = {}

M.new = function(deps)
  local hosts = {}

  hosts.pick = function(float, opts)
    local picker = {
      source = opts.source,
      hosts = {},
      shown = {},
      marked = vim.deepcopy(opts.marked),
      filter = "",
      selected = 1,
      loaded = false,
    }
    local keys

    local show = function()
      picker.shown = vim.tbl_filter(function(host)
        return inventory.matches(host, picker.filter)
      end, picker.hosts)
      picker.selected = math.max(1, math.min(picker.selected, #picker.shown))
      local width, wide = deps.float.size()
      local lines, legend, title = present.lines(picker, width, wide)
      float.show(lines, keys, present.HEAD + picker.selected, legend, title)
    end

    local move = function(step)
      return function()
        picker.selected = picker.selected + step
        show()
      end
    end

    local chosen = function()
      local names = {}
      for _, host in ipairs(picker.hosts) do
        if vim.tbl_contains(picker.marked, host.name) then
          names[#names + 1] = host.name
        end
      end
      for _, name in ipairs(picker.marked) do
        if not vim.tbl_contains(names, name) then
          names[#names + 1] = name
        end
      end
      return names
    end

    keys = {
      j = move(1),
      k = move(-1),
      ["<Down>"] = move(1),
      ["<Up>"] = move(-1),
      ["<Space>"] = function()
        local host = picker.shown[picker.selected]
        if not host then
          return
        end
        for index, name in ipairs(picker.marked) do
          if name == host.name then
            table.remove(picker.marked, index)
            show()
            return
          end
        end
        picker.marked[#picker.marked + 1] = host.name
        show()
      end,
      ["/"] = function()
        picker.filter = deps.ask(present.filter_prompt, picker.filter) or picker.filter
        picker.selected = 1
        show()
      end,
      ["<CR>"] = function()
        if opts.required and #picker.marked == 0 then
          deps.notify(present.none_marked(), vim.log.levels.WARN)
          return
        end
        picker.loaded = nil
        opts.done(chosen())
      end,
      q = function()
        picker.loaded = nil
        opts.cancel()
      end,
    }

    show()
    deps.read(opts.root, function(lines, problem)
      if picker.loaded ~= false or not float.is_open() then
        return
      end
      picker.loaded = true
      if lines then
        picker.hosts = inventory.hosts(lines)
      else
        picker.problem = present.unreadable(problem)
      end
      show()
    end)
  end

  return hosts
end

return M
