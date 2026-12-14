local t = require("test.testutil")
local treesitter = require("pantry.treesitter")

local in_buffer = function(filetype, lines, read)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_call(buf, function()
    vim.cmd("noautocmd setlocal filetype=" .. filetype)
  end)
  local done, result = pcall(read, buf)
  vim.api.nvim_buf_delete(buf, { force = true })
  assert(done, result)
  return result
end

t.describe("treesitter", function()
  t.it("reads the tree of a ps1 buffer with the powershell parser", function()
    local language = in_buffer("ps1", { "function Greet {}" }, function(buf)
      return select(2, treesitter.root(buf))
    end)

    t.eq("powershell", language)
  end)

  t.it("finds the node under the cursor in a tex buffer with the latex parser", function()
    local node_type = in_buffer("tex", { "\\section{Intro}" }, function(buf)
      local node = treesitter.node_at(buf, { 0, 10 })
      return node and node:type()
    end)

    t.eq("word", node_type)
  end)

  for filetype, parser in pairs({
    typescriptreact = "tsx",
    javascriptreact = "javascript",
    sh = "bash",
    cs = "c_sharp",
    gitconfig = "git_config",
    dosini = "ini",
    jsonc = "json",
  }) do
    t.it(("reads the tree of a %s buffer with the %s parser"):format(filetype, parser), function()
      local language = in_buffer(filetype, { "" }, function(buf)
        return select(2, treesitter.root(buf))
      end)

      t.eq(parser, language)
    end)
  end
end)
