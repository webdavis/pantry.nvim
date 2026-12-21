local t = require("test.testutil")
local files = require("pantry.ansible.project.files")
local eq = t.eq

t.describe("ansible project files", function()
  local path, buf, parsed, reader

  t.before_each(function()
    path = vim.fn.resolve(vim.fn.tempname()) .. ".yml"
    buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(buf, path)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "- name: one", "- name: two" })
    parsed = {}
    reader = files.new({
      read = function(text)
        parsed[#parsed + 1] = text
        return {}
      end,
    })
  end)

  t.after_each(function()
    vim.api.nvim_buf_delete(buf, { force = true })
  end)

  t.it("a buffer whose changedtick moved without a change to its text is not parsed again", function()
    reader.lines(path)
    vim.api.nvim_buf_set_lines(buf, 0, 1, false, { "- name: one" })
    reader.lines(path)

    eq({ "- name: one\n- name: two" }, parsed)
  end)

  t.it("a buffer whose text changed is parsed again", function()
    reader.lines(path)
    vim.api.nvim_buf_set_lines(buf, 0, 1, false, { "- name: three" })

    eq({ "- name: three", "- name: two" }, reader.lines(path))
    eq({ "- name: one\n- name: two", "- name: three\n- name: two" }, parsed)
  end)
end)
