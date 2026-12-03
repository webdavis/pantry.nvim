local t = require("test.testutil")
local eq = t.eq

t.describe("search multiline patterns", function()
  t.it("distinguishes line break atoms from literal characters and line anchors", function()
    local examples = {
      { [[foo\nbar]], true },
      { [[\n]], true },
      { [[\\n]], false },
      { [[\\\n]], true },
      { [[\_s\+]], true },
      { [[\V\_.]], true },
      { [[\_\S]], true },
      { [=[\_[^abc]]=], true },
      { [=[\_[abc]=], false },
      { [[\_^foo\_$]], false },
      { [[\\_s]], false },
      { [=[foo[\n]bar]=], true },
      { [=[foo[^\n]bar]=], false },
      { [=[foo[\n-z]bar]=], false },
      { [=[foo[\\n\_s]bar]=], false },
      { [=[foo[[:alpha:]\n]bar]=], true },
      { [=[foo[[:alpha:]\_s]bar]=], false },
      { [=[\Mfoo\[^\n]bar]=], false },
      { [=[\Mfoo[^\n]bar]=], true },
      { [=[\Vfoo\[^\n]bar]=], false },
      { [=[\vfoo\[^\n]bar]=], true },
      { [=[\vfoo[^\n]bar]=], false },
      { [=[foo\%[^\nbar]]=], true },
      { [=[\vfoo%[^\nbar]]=], true },
      { [=[foo\%[[\_s]bar]]=], false },
      { [[foo\%d10bar]], false },
      { "foo\nbar", false },
      { [=[foo\[^\n]bar]=], false, false },
    }

    local spans_lines = require("pantry.search.multiline")
    for _, example in ipairs(examples) do
      local pattern, expected, magic = unpack(example, 1, 3)
      local spans = spans_lines(pattern, magic)

      eq({ pattern, expected }, { pattern, spans })
    end
  end)

  t.it("counts only newline atoms that the selected engine can use", function()
    local examples = {
      { [=[foo[a-z-\n]bar]=], true },
      { [=[foo[\x61-\x7a-\n]bar]=], true },
      { [=[foo[é-ê-\n]bar]=], true },
      { [=[\%#=1foo[\n-z]bar]=], true },
      { [=[\%#=2foo[\n-z]bar]=], false },
      { [=[foo[\n-z]bar]=], true, 1 },
      { [=[\%#=2foo[^0-9\n]bar]=], true },
      { [=[\%#=1foo[^0-9\n]bar]=], false },
      { [=[foo[^A-Za-z_\n]bar]=], true },
      { [=[foo[[.].]\_s]bar]=], false },
      { [==[foo[[=]=]\_s]bar]==], false },
      { [=[foo[[.].]\n]bar]=], true },
      { [[foo\n\{0}bar]], false },
      { [[foo\n\{0,}bar]], true },
      { [[foo\_s\{,0}bar]], false },
      { [[foo\(\n\)\{-0,0}bar]], false },
      { [[\vfoo%(\n){0}bar]], false },
      { [=[foo\%[\n]\{0}bar]=], false },
      { [=[foo\_[^x]\{00}bar]=], false },
    }
    local spans_lines = require("pantry.search.multiline")

    for _, example in ipairs(examples) do
      local pattern, expected, engine = unpack(example)
      local spans = spans_lines(pattern, true, engine)

      eq({ pattern, expected }, { pattern, spans })
    end
  end)

  t.it("preserves literal collection escapes without making newline literal", function()
    local spans_lines = require("pantry.search.multiline")
    local pattern = [=[foo[\t\^\\]bar\t]=]

    local spans, scan_pattern = spans_lines(pattern, true, 0, true)

    eq(false, spans)
    eq([=[foo[\\t\^\\]bar\t]=], scan_pattern)
    eq(true, spans_lines([=[foo[\n]bar]=], true, 0, true))
  end)
end)
