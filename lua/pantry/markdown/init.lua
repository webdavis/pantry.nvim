local cursor = require("pantry.cursor")
local keys = require("pantry.keys")
local registry = require("pantry.markdown.core.registry")
local toggle = require("pantry.markdown.toggle")
local tree = require("pantry.markdown.core.tree")
local rows = require("pantry.rows")
local treesitter = require("pantry.treesitter")

local M = {}

local group = "pantry.markdown"
local keymaps = keys.new()
local filetype_autocmd

local jump = function(read_rows, direction)
  local target = function(buf, position, dir, count)
    return rows.step(read_rows(buf), position[1], dir, count)
  end
  return function()
    cursor.jump(target, direction, vim.v.count1)
  end
end

local map = function(buf, off, mappings)
  for _, key in ipairs(mappings) do
    if not off[vim.keycode(key.lhs)] then
      keymaps.map(key.modes, key.lhs, key.action, { buffer = buf, desc = "markdown: " .. key.desc })
    end
  end
end

M.is_enabled = function()
  return filetype_autocmd ~= nil
end

M.disable = function()
  if filetype_autocmd then
    pcall(vim.api.nvim_del_autocmd, filetype_autocmd)
    filetype_autocmd = nil
  end
  keymaps.unmap()
end

M.setup = function(opts)
  local off = keys.turned_off(opts, "pantry.markdown")
  for lhs in pairs(opts and opts.keys or {}) do
    keys.validate_lhs(("pantry.markdown.keys[%q]"):format(lhs), lhs)
  end
  M.disable()
  local read_tree = tree.new(treesitter.captures, vim.treesitter.query.parse, treesitter.start_rows)
  local mappings = registry.new({
    next_checkbox = jump(read_tree.checkboxes, 1),
    previous_checkbox = jump(read_tree.checkboxes, -1),
    next_fence = jump(read_tree.fences, 1),
    previous_fence = jump(read_tree.fences, -1),
    toggle_task = toggle.new(vim.api),
  })
  filetype_autocmd = vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup(group, { clear = false }),
    pattern = "markdown",
    callback = function(event)
      map(event.buf, off, mappings)
    end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "markdown" then
      map(buf, off, mappings)
    end
  end
end

return M
