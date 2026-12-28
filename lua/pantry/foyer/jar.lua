local hosts = require("pantry.foyer.host")
local options = require("pantry.foyer.options")
local start = require("pantry.foyer.start")

local M = {}

M.new = function(screen, tools, highlights, report_health)
  local jar = {}
  local config = options.resolve({})
  local enabled = false
  local command
  local startup_events = {}

  local foyer_command = function()
    return vim.api.nvim_get_commands({ builtin = false }).Foyer
  end

  jar.open = function()
    local host = hosts.find()
    if host then
      screen.show(config, tools, nil, host)
    else
      tools.notify("No window here can show the foyer screen")
    end
  end

  jar.close = function()
    screen.close()
  end

  jar.is_enabled = function()
    return enabled
  end

  jar.health = function()
    report_health(
      "foyer",
      enabled,
      "The foyer screen shows no branch and no Changed section. Recent lists files that git ignores."
    )
  end

  jar.disable = function()
    for _, id in ipairs(startup_events) do
      pcall(vim.api.nvim_del_autocmd, id)
    end
    startup_events = {}
    local current = foyer_command()
    if command and current and current.callback == command then
      vim.api.nvim_del_user_command("Foyer")
    end
    command = nil
    highlights.remove()
    screen.close()
    config, enabled = options.resolve({}), false
  end

  jar.setup = function(opts)
    local resolved = options.resolve(opts == nil and {} or opts)
    jar.disable()
    if resolved.enabled == false then
      return
    end
    config, enabled = resolved, true
    if not foyer_command() then
      command = function()
        jar.open()
      end
      vim.api.nvim_create_user_command("Foyer", command, { desc = "Show the foyer screen" })
    end
    highlights.install()
    if not config.autoopen then
      return
    end
    local stdin = false
    startup_events[1] = vim.api.nvim_create_autocmd("StdinReadPre", {
      callback = function()
        stdin = true
      end,
    })
    startup_events[2] = vim.api.nvim_create_autocmd("VimEnter", {
      once = true,
      callback = function()
        local host = hosts.find()
        if not host then
          return
        end
        local buf = vim.api.nvim_win_get_buf(host)
        local state = {
          arguments = #vim.v.argf,
          name = vim.api.nvim_buf_get_name(buf),
          lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false),
          stdin = stdin,
          reason = vim.v.startreason,
          argv = vim.v.argv,
        }
        if start.is_bare(state) then
          screen.show(config, tools, true, host)
        end
      end,
    })
  end

  return jar
end

return M
