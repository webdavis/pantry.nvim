local t = require("test.testutil")
local Helpers = require("tests.helpers")
local v = require("tests.helpers.ansible_vault")
local n = Helpers.n
local eq = t.eq

local enable_server = function(root_dir)
  n.exec_lua(
    [[
    _G.heard = {}
    local server = function(dispatchers)
      local closing = false
      return {
        request = function(method, _, callback)
          if method == "initialize" then
            callback(nil, { capabilities = { textDocumentSync = 1 } })
          else
            callback(nil, vim.NIL)
          end
          return true, 1
        end,
        notify = function(method, params)
          table.insert(_G.heard, vim.inspect(params))
          if method == "exit" then
            dispatchers.on_exit(0, 15)
          end
        end,
        is_closing = function()
          return closing
        end,
        terminate = function()
          closing = true
        end,
      }
    end
    local config = { cmd = server, filetypes = { "yaml", "yaml.ansible" }, root_markers = { "ansible.cfg" } }
    if ... then
      config.root_dir = function(_, on_dir)
        on_dir(vim.fn.getcwd())
      end
    end
    vim.lsp.config("scratch", config)
    vim.lsp.enable("scratch")
  ]],
    root_dir
  )
end

local flush = function()
  n.exec_lua([[
    vim.lsp.buf_request_sync(0, "workspace/symbol", { query = "" })
    local done = false
    vim.schedule(function()
      done = true
    end)
    vim.wait(10000, function()
      return done
    end)
  ]])
end

local heard = function()
  return n.exec_lua(
    [[
    local found = {}
    for _, said in ipairs(_G.heard) do
      if said:find(..., 1, true) then
        found[#found + 1] = said
      end
    end
    return { found, #vim.lsp.get_clients({ bufnr = 0 }) }
  ]],
    v.MARKER
  )
end

-- An init file sets the jar up before Neovim adds its file type autocommands, so the jar's run first.
local setup_before_filetypes = function()
  n.exec_lua([[
    vim.cmd("filetype off")
    vim.g.did_load_filetypes = nil
  ]])
  v.setup()
  n.command("filetype on")
end

t.describe("ansible vault and language servers", function()
  Helpers.new_child()

  t.it("a language server never gets a vault opened by a jar set up before file type detection", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default, ["vars.yml"] = { "plain: value" } })
    setup_before_filetypes()
    enable_server(false)
    n.command("edit " .. root .. "/vars.yml")
    v.wait_for("return #vim.lsp.get_clients({ bufnr = 0 }) == 1")

    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")
    flush()

    eq({ {}, 0 }, heard())
  end)

  t.it("a language server enabled after a vault opens never gets its decrypted text", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    setup_before_filetypes()
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")

    enable_server(false)
    flush()

    eq({ {}, 0 }, heard())
  end)

  t.it("setting a decrypted vault's file type again hands it to no language server", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    setup_before_filetypes()
    enable_server(false)
    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")

    n.command("set filetype=yaml")
    flush()

    eq({ {}, 0 }, heard())
  end)

  t.it("a language server that starts for the file type never gets a vault's decrypted text", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default, ["vars.yml"] = { "plain: value" } })
    enable_server(false)
    setup_before_filetypes()
    n.command("edit " .. root .. "/vars.yml")
    v.wait_for("return #vim.lsp.get_clients({ bufnr = 0 }) == 1")

    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")
    n.command("edit!")
    flush()

    eq({ {}, 0 }, heard())
  end)

  t.it("a language server that finds its root later never gets a vault's decrypted text", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default, ["vars.yml"] = { "plain: value" } })
    enable_server(true)
    setup_before_filetypes()
    n.command("edit " .. root .. "/vars.yml")
    v.wait_for("return #vim.lsp.get_clients({ bufnr = 0 }) == 1")

    n.command("edit " .. root .. "/vault.yml")
    v.wait_decrypted(root .. "/vault.yml")
    flush()

    eq({ {}, 0 }, heard())
  end)

  t.it("a language server attached before the jar is set up is detached before a vault decrypts", function()
    v.needs_ansible()
    local root = v.project({ ["vault.yml"] = v.VAULTS.default })
    enable_server(false)
    n.command("edit " .. root .. "/vault.yml")
    v.wait_for("return #vim.lsp.get_clients({ bufnr = 0 }) == 1")
    v.setup()

    n.command("edit!")
    v.wait_decrypted(root .. "/vault.yml")
    flush()

    eq({ {}, 0 }, heard())
  end)
end)
