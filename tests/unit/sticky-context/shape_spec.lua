local t = require("test.testutil")
local blocks = require("pantry.blocks")
local shape = require("pantry.sticky-context.read.shape")

local LUA = {
  "local setup = function() end",
  "",
  "local run = function(items)",
  "  -- TODO: batch these",
  "  for _, item in ipairs(items) do",
  "    if item.ready then",
  "      if item.late then",
  "        return 1",
  "      elseif item.early then",
  "        return 2",
  "      end",
  "    end",
  "  end",
  "  local inner = function()",
  "    if true then return 3 end",
  "  end",
  "  return 0",
  "end",
  "",
  "local teardown = function() end",
}

local shape_of_run = function()
  local source = table.concat(LUA, "\n")
  local root = vim.treesitter.get_string_parser(source, "lua"):parse()[1]:root()
  local list = require("pantry.blocks.languages.lua")
  local kind_of = function(node)
    return list[node:type()]
  end
  local node = root:named_descendant_for_range(2, 14, 2, 14)
  while node:type() ~= "function_definition" do
    node = node:parent()
  end
  return shape.of(node, kind_of, function(child)
    return vim.treesitter.get_node_text(child, source)
  end)
end

local measure = function(language, source)
  local root, kind_of = blocks.parse(source, language)
  return shape.of(root, kind_of, function(node)
    return vim.treesitter.get_node_text(node, source)
  end)
end

t.describe("sticky-context shape", function()
  t.it("counts the branches and loops of the function, not of a function inside it", function()
    local found = shape_of_run()

    t.eq(4, found.branches)
  end)

  t.it("measures how deep the branches nest, counting an elseif as no deeper", function()
    local found = shape_of_run()

    t.eq(3, found.depth)
  end)

  t.it("counts the places the function returns from", function()
    local found = shape_of_run()

    t.eq(3, found.returns)
  end)

  t.it("counts the TODO and FIXME notes in the comments of the function", function()
    local found = shape_of_run()

    t.eq({ todo = 1, fixme = 0 }, found.notes)
  end)

  t.it("names the functions above and below it", function()
    local found = shape_of_run()

    t.eq({ above = "setup", below = "teardown" }, found.neighbours)
  end)

  t.it("counts a switch and its nested if without counting the case or default arm", function()
    local source = [[
switch (color) {
  case "blue":
    if (ready) paint();
    break;
  default:
    clear();
}
]]

    local found = measure("javascript", source)

    t.eq({ 2, 2 }, { found.depth, found.branches })
  end)

  t.it("counts a Go if inside a switch as only two levels", function()
    local source = [[
switch color {
case "blue":
  if ready {
    paint()
  }
default:
  clear()
}
]]

    local found = measure("go", source)

    t.eq({ 2, 2 }, { found.depth, found.branches })
  end)

  t.it("counts each tested Ruby alternative at the same depth and skips else", function()
    local source = [[
if red
  paint_red
elsif blue
  paint_blue
elsif green
  paint_green
else
  clear
end
]]

    local found = measure("ruby", source)

    t.eq({ 1, 3 }, { found.depth, found.branches })
  end)

  t.it("counts an Elixir if with an else as one decision", function()
    local source = [[
if ready do
  paint()
else
  clear()
end
]]

    local found = measure("elixir", source)

    t.eq({ 1, 1 }, { found.depth, found.branches })
  end)

  t.it("counts a Zig switch and a nested if but not the switch arm", function()
    local source = [[
const color = switch (value) {
    0 => if (ready) red else blue,
    else => blue,
};
]]

    local found = measure("zig", source)

    t.eq({ 2, 2 }, { found.depth, found.branches })
  end)
end)
