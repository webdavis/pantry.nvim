local highlights = require("pantry.foyer.highlights")
local options = require("pantry.foyer.options")
local start = require("pantry.foyer.start")

local M = {}

M.new = function(screen, tools)
  local jar = {}
  local config = options.resolve({})
  local enabled = false

  jar.open = function()
    screen.show(config, tools)
  end

  jar.is_enabled = function()
    return enabled
  end

  jar.disable = function()
    pcall(vim.api.nvim_del_augroup_by_name, "pantry.foyer")
    pcall(vim.api.nvim_del_user_command, "Foyer")
    highlights.remove()
    screen.close()
    config, enabled = options.resolve({}), false
  end

  jar.setup = function(opts)
    local resolved = options.resolve(opts or {})
    jar.disable()
    if resolved.enabled == false then
      return
    end
    config, enabled = resolved, true
    local group = vim.api.nvim_create_augroup("pantry.foyer", {})
    vim.api.nvim_create_user_command("Foyer", jar.open, { desc = "Show the foyer screen" })
    highlights.install()
    if not config.auto then
      return
    end
    local stdin = false
    vim.api.nvim_create_autocmd("StdinReadPre", {
      group = group,
      callback = function()
        stdin = true
      end,
    })
    vim.api.nvim_create_autocmd("VimEnter", {
      group = group,
      once = true,
      callback = function()
        local state = {
          arguments = #vim.v.argf,
          name = vim.api.nvim_buf_get_name(0),
          lines = vim.api.nvim_buf_get_lines(0, 0, -1, false),
          stdin = stdin,
          reason = vim.v.startreason,
        }
        if start.is_bare(state) then
          jar.open()
        end
      end,
    })
  end

  return jar
end

return M
