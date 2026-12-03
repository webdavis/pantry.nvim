local leaks = require("tests.helpers.leaks")

local M = {}

M.client = function(answers)
  return leaks.track({
    name = "fake",
    offset_encoding = "utf-8",
    root_dir = "/project",
    supports_method = function(_, method)
      return answers[method] ~= nil
    end,
    request = function(_, method, params, callback)
      local answer = answers[method]
      callback(nil, type(answer) == "function" and answer(params) or answer)
      return true
    end,
  }, "sticky LSP client")
end

local function node(kind, row, names, parent)
  return {
    type = function()
      return kind
    end,
    start = function()
      return row, 0
    end,
    field = function(_, name)
      return { names and names[name] }
    end,
    named_child_count = function()
      return 0
    end,
    parent = function()
      return parent
    end,
  }
end

M.go_reader = function(new)
  local client = M.client({
    ["textDocument/implementation"] = {
      { uri = "file:///project/main.go", range = { start = { line = 1, character = 0 } } },
    },
  })
  local draw = node("field_identifier", 0)
  draw.text = "Draw"
  local display = node("type_identifier", 1)
  display.text = "Display"
  local interface = node("type_spec", 1, { name = display })
  local required = node("method_elem", 1, { name = draw }, node("interface_type", 1, nil, interface))
  local method = node("method_declaration", 0, { name = draw })
  local doc = {
    file = "/project/main.go",
    language = "go",
    kind_of = function(subject)
      return (subject == method or subject == required) and "function" or nil
    end,
    line = function()
      return "Draw"
    end,
    root = {
      named_descendant_for_range = function()
        return required
      end,
    },
  }
  local request = leaks.track(
    new({
      clients = function()
        return { client }
      end,
      text_of = function(subject)
        return subject.text
      end,
      uri_of = vim.uri_from_fname,
      path_of = vim.uri_to_fname,
      byte_index = vim.str_byteindex,
      utf_index = vim.str_utfindex,
    }),
    "Go method fact reader"
  )
  return function()
    local found
    request(doc, method, function(values)
      found = values
    end)
    return found
  end
end

return M
