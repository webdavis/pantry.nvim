local t = require("test.testutil")
local Helpers = require("tests.helpers")
local Screen = require("test.functional.ui.screen")
local n = Helpers.n

local open_source

t.describe("sticky-context language server header", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("redraws the pinned function when the language server answers without another cursor move", function()
    open_source()
    local screen = Screen.new(80, 24, nil, n.get_session())

    n.fn.winrestview({ topline = 2, lnum = 5 })
    n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])

    screen:expect({ any = "1 caller in 1 file" })
  end)

  t.it("refreshes cached callers after another open file changes", function()
    local other = open_source()
    local screen = Screen.new(80, 24, nil, n.get_session())
    n.fn.winrestview({ topline = 2, lnum = 5 })
    n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])
    screen:expect({ any = "1 caller in 1 file" })

    n.api.nvim_buf_set_lines(other, 1, 2, false, { "  local alias = parse" })
    n.api.nvim_exec_autocmds("TextChanged", { buffer = other })

    screen:expect({ any = "1 reference", timeout = 500 })
  end)
end)

open_source = function()
  return n.exec_lua([[
    local other = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(other, "/project/callers.lua")
    vim.bo[other].filetype = "lua"
    vim.api.nvim_buf_set_lines(other, 0, -1, false, { "local function use()", "  parse()", "end" })
    vim.api.nvim_buf_set_name(0, "/project/facts.lua")
    vim.bo.filetype = "lua"
    vim.wo.scrolloff = 0
    vim.api.nvim_buf_set_lines(0, 0, -1, false, {
      "local function parse()", "  local a = 1", "  local b = 2", "  local c = 3",
      "  return a + b + c", "end",
    })
    vim.lsp.start({
      name = "sticky-test",
      cmd = function(dispatch)
        local id = 0
        return {
          request = function(method, _, reply)
            id = id + 1
            vim.schedule(function()
              if method == "initialize" then
                reply(nil, { capabilities = { referencesProvider = true } })
              elseif method == "textDocument/references" then
                reply(nil, {
                  { uri = vim.uri_from_bufnr(other), range = { start = { line = 1, character = 2 } } },
                })
              else
                reply(nil, nil)
              end
            end)
            return true, id
          end,
          notify = function() return true end,
          is_closing = function() return false end,
          terminate = function() dispatch.on_exit(0, 0) end,
        }
      end,
    })
    return other
  ]])
end
