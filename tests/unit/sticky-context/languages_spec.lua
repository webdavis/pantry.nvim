local t = require("test.testutil")
local parsers = require("tests.helpers.grammars")
local scopes = require("pantry.sticky-context.read.scopes")

local chain_at_cursor = function(language, marked)
  local before = marked:match("^(.-)|")
  local source = marked:gsub("|", "", 1)
  local row = select(2, before:gsub("\n", ""))
  local column = #before:match("[^\n]*$")
  local root = vim.treesitter.get_string_parser(source, language):parse()[1]:root()
  local node = root:named_descendant_for_range(row, column, row, column)
  local kinds = require("pantry.sticky-context.languages." .. language)
  local chain = {}
  for _, scope in ipairs(scopes.chain(node, row + 1, kinds)) do
    chain[#chain + 1] = ("%d %s"):format(scope.line, scope.kind)
  end
  return chain
end

t.describe("sticky-context languages", function()
  parsers.use()

  t.it("lists the enclosing else branch in Lua", function()
    local source = [[
if ready then
  start()
elseif busy then
  wait()
else
  |stop()
end]]

    t.eq({ "1 condition", "5 condition" }, chain_at_cursor("lua", source))
  end)

  t.it("lists the enclosing blocks of JSON", function()
    local source = [[
{
  "servers": [
    {
      "tls": {
        "on": |true
      }
    }
  ]
}]]

    t.eq({ "1 data", "2 key", "3 data", "4 key" }, chain_at_cursor("json", source))
  end)

  t.it("lists the enclosing blocks of YAML", function()
    local source = [[
servers:
  - name: a
    tls:
      on: true
      list:
        - |x
]]

    t.eq({ "1 key", "2 data", "3 key", "5 key" }, chain_at_cursor("yaml", source))
  end)

  t.it("lists the enclosing blocks of TOML", function()
    local source = [==[
[server]
name = "a"

[[hosts]]
ports = [
  1,
  |2,
]
]==]

    t.eq({ "4 key", "5 key" }, chain_at_cursor("toml", source))
  end)

  t.it("lists the enclosing blocks of Markdown", function()
    local source = [==[
# Title

text

## Section

- item
  - nested
    |more
]==]

    t.eq({ "1 key", "5 key", "7 data", "8 data" }, chain_at_cursor("markdown", source))
  end)

  t.it("lists the enclosing blocks of Python", function()
    local source = [==[
class A(B):
    def run(self):
        for x in y:
            while x:
                if x:
                    pass
                elif y:
                    |pass
]==]

    t.eq(
      { "1 class", "2 function", "3 loop", "4 loop", "5 condition", "7 condition" },
      chain_at_cursor("python", source)
    )
  end)

  t.it("lists the enclosing blocks of Rust", function()
    local source = [==[
impl A for B {
    fn run(&self) {
        for x in y {
            while x {
                loop {
                    if x {
                        match y {
                            Some(z) => {
                                |go();
                            }
                        }
                    }
                }
            }
        }
    }
}]==]

    t.eq(
      { "1 class", "2 function", "3 loop", "4 loop", "5 loop", "6 condition", "7 condition", "8 condition" },
      chain_at_cursor("rust", source)
    )
  end)

  t.it("lists the enclosing blocks of Swift", function()
    local source = [==[
class A: B {
    func run() {
        for x in y {
            while x {
                switch x {
                case 1:
                    if x {
                        |go()
                    }
                }
            }
        }
    }
}]==]

    t.eq(
      { "1 class", "2 function", "3 loop", "4 loop", "5 condition", "6 condition", "7 condition" },
      chain_at_cursor("swift", source)
    )
  end)

  t.it("lists the enclosing blocks of Bash", function()
    local source = [==[
run() {
  for x in y; do
    while true; do
      if x; then
        go
      elif y; then
        case $x in
          a)
            |go
            ;;
        esac
      fi
    done
  done
}]==]

    t.eq(
      { "1 function", "2 loop", "3 loop", "4 condition", "6 condition", "7 condition", "8 condition" },
      chain_at_cursor("bash", source)
    )
  end)
end)
