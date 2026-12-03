local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("sticky-context language server header", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("redraws the pinned function when the language server answers without another cursor move", function()
    n.exec_lua([[
      vim.api.nvim_buf_set_name(0, "/project/facts.lua")
      vim.bo.filetype = "lua"
      vim.wo.scrolloff = 0
      vim.api.nvim_buf_set_lines(0, 0, -1, false, {
        "local function parse()", "  local a = 1", "  local b = 2", "  local c = 3",
        "  return a + b + c", "end", "local function use()", "  parse()", "end",
      })
      vim.lsp.start({
        name = "sticky-test",
        cmd = function(dispatch)
          return {
            request = function(method, params, reply)
              vim.schedule(function()
                if method == "initialize" then
                  reply(nil, { capabilities = { referencesProvider = true } })
                elseif method == "textDocument/references" then
                  reply(nil, {
                    { uri = params.textDocument.uri, range = { start = { line = 7, character = 2 } } },
                  })
                else
                  reply(nil, nil)
                end
              end)
              return true, 1
            end,
            notify = function() return true end,
            is_closing = function() return false end,
            terminate = function() dispatch.on_exit(0, 0) end,
          }
        end,
      })
    ]])

    n.fn.winrestview({ topline = 2, lnum = 5 })
    local shown = n.exec_lua([[
      vim.api.nvim_exec_autocmds("WinScrolled", {})
      return vim.wait(700, function()
        for _, win in ipairs(vim.api.nvim_list_wins()) do
          if vim.w[win].pantry_sticky_context then
            local text = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, 1, false)[1]
            if text and text:find("1 caller in 1 file", 1, true) then
              return true
            end
          end
        end
      end, 10)
    ]])

    t.eq(true, shown)
  end)
end)
