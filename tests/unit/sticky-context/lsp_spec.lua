local t = require("test.testutil")
local fake = require("tests.helpers.sticky_lsp")
local leaks = require("tests.helpers.leaks")
local facts = require("pantry.sticky-context.core.facts")
local wording = require("pantry.sticky-context.present.wording")
local blocks = require("pantry.blocks")

local LIMITS = { nesting = 5, complexity = 12, exits = 6, arguments = 5 }
local CURRENT = "/project/main.lua"
local TARGET = { "local function parse()", "  return 1", "end" }

local make_sut

t.describe("sticky-context language server facts", function()
  leaks.fail_on_survivors()

  t.it("groups call sites by their enclosing function", function()
    local read = make_sut(TARGET, {
      ["textDocument/references"] = {
        { uri = "file:///project/main.lua", range = { start = { line = 4, character = 2 } } },
        { uri = "file:///project/main.lua", range = { start = { line = 5, character = 2 } } },
        { uri = "file:///project/other.lua", range = { start = { line = 1, character = 6 } } },
      },
    }, {
      [CURRENT] = {
        "local function parse()",
        "  return 1",
        "end",
        "local function first()",
        "  parse()",
        "  parse()",
        "end",
      },
      ["/project/other.lua"] = { "local function second()", "  mod.parse()", "end" },
    })

    local shown = read()

    t.eq("callers first, second", shown[1])
  end)

  t.it("names the calling functions, this file's first and in source order", function()
    local read = make_sut(TARGET, {
      ["textDocument/references"] = {
        { uri = "file:///project/other.lua", range = { start = { line = 1, character = 6 } } },
        { uri = "file:///project/main.lua", range = { start = { line = 7, character = 2 } } },
        { uri = "file:///project/main.lua", range = { start = { line = 4, character = 2 } } },
      },
    }, {
      [CURRENT] = {
        "local function parse()",
        "  return 1",
        "end",
        "local function first()",
        "  parse()",
        "end",
        "local function later()",
        "  parse()",
        "end",
      },
      ["/project/other.lua"] = { "local function second()", "  mod.parse()", "end" },
    })
    local found

    read(function(values)
      found = values.callers.names
    end)

    t.eq({ "first", "later", "second" }, found)
  end)

  t.it("names Bash callers and calls from outside any function the top level", function()
    local read = make_sut({
      "work() {",
      "  echo working",
      "}",
      "first() { work; work; }",
      "work",
    }, {}, nil, { language = "bash", file = "/project/main.sh", row = 0, col = 1 })
    local found

    read(function(values)
      found = values.callers.names
    end)

    t.eq({ "first", "top level" }, found)
  end)

  t.it("reports distinct reference locations when the count differs from callers", function()
    local first = { uri = "file:///project/main.lua", range = { start = { line = 3, character = 10 } } }
    local read = make_sut({ "local function parse() return 1 end", "", "", "local f = parse", "local g = parse" }, {
      ["textDocument/references"] = {
        first,
        first,
        { uri = "file:///project/main.lua", range = { start = { line = 4, character = 10 } } },
      },
    })

    local shown = read()

    t.eq({ "2 references" }, shown)
  end)

  t.it("names distinct project calls in body order without counting a nested function's calls", function()
    local read = make_sut({
      "local function run()",
      "  local function later() ignored() end",
      "  parse(); render()",
      "  parse(); print(); save()",
      "end",
    }, {
      ["textDocument/definition"] = function(params)
        local row, col = params.position.line, params.position.character
        local file = row == 1 and "ignored.lua"
          or row == 2 and (col == 2 and "parse.lua" or "render.lua")
          or row == 3 and (col == 2 and "parse.lua" or col == 20 and "save.lua")
        return {
          uri = file and "file:///project/" .. file or "file:///project/node_modules/builtin.lua",
          range = { start = { line = 0, character = 0 } },
        }
      end,
    })

    local shown = read()

    t.eq({ "calls parse, render, save" }, shown)
  end)

  t.it("finds project calls in an Elixir keyword body", function()
    local read = make_sut({ "def run,", "  do: helper()" }, {
      ["textDocument/definition"] = {
        uri = "file:///project/helper.ex",
        range = { start = { line = 0, character = 4 } },
      },
    }, nil, { language = "elixir", file = "/project/main.ex", row = 0, col = 4 })

    local shown = read()

    t.eq({ "calls helper" }, shown)
  end)

  t.it("counts each implementing method once without counting the requested method or a class", function()
    local read = make_sut({ "class Face:", "    def draw(self):", "        pass" }, {
      ["textDocument/implementation"] = {
        { uri = "file:///project/main.py", range = { start = { line = 1, character = 8 } } },
        { targetUri = "file:///project/other.py", targetSelectionRange = { start = { line = 1, character = 8 } } },
        { uri = "file:///project/other.py", range = { start = { line = 1, character = 4 } } },
        { uri = "file:///project/other.py", range = { start = { line = 0, character = 6 } } },
      },
    }, {
      ["/project/other.py"] = { "class Window:", "    def draw(self):", "        return 1" },
    }, { language = "python", file = "/project/main.py", row = 1, col = 8 })

    local shown = read()

    t.eq({ "1 implementation" }, shown)
  end)

  t.it("adds the inferred Lua return using hover on the function keyword", function()
    local read = make_sut({ "local function ready()", "  return true", "end" }, {
      ["textDocument/hover"] = function(params)
        if params.position.character == 6 then
          return {
            contents = { kind = "markdown", value = "```lua\nfunction ready()\n  -> flag: boolean\n```\nReady." },
          }
        end
        return { contents = "No type known here." }
      end,
    })

    local shown = read()

    t.eq({ "returns boolean" }, shown)
  end)

  t.it("resolves the terminal name of a qualified TypeScript interface", function()
    local read = make_sut({
      "interface Display { draw(): void }",
      "class Screen implements api.Display {",
      "  draw() {}",
      "}",
    }, {
      ["textDocument/definition"] = function(params)
        if params.position.character == 28 then
          return { uri = "file:///project/main.ts", range = { start = { line = 0, character = 10 } } }
        end
      end,
    }, nil, { language = "typescript", file = "/project/main.ts", row = 2, col = 2 })

    local shown = read()

    t.eq({ "implements Display" }, shown)
  end)

  t.it("identifies the trait implemented by a Rust method without asking the server", function()
    local read = make_sut({
      "impl Display for Message {",
      "    fn fmt(&self) {",
      "    }",
      "}",
    }, {}, nil, { language = "rust", file = "/project/main.rs", row = 1, col = 7 })

    local shown = read()

    t.eq({ "implements Display" }, shown)
  end)

  t.it("follows a base class through an alias and a parent that does not define the method", function()
    local read = make_sut({
      "class Checkout(ParentAlias):",
      "    def pay(self):",
      "        return 1",
      "class Parent(Base):",
      "    pass",
      "class Base:",
      "    def pay(self):",
      "        return 0",
    }, {
      ["textDocument/definition"] = function(params)
        local row = params.position.line == 0 and 3 or 5
        return { uri = "file:///project/checkout.py", range = { start = { line = row, character = 6 } } }
      end,
    }, nil, { language = "python", file = "/project/checkout.py", row = 1, col = 8 })

    local shown = read()

    t.eq({ "overrides Base.pay" }, shown)
  end)

  t.it("limits approximate callers to the current file when an unsaved file adds a second definition", function()
    local read = make_sut(
      {
        "local function parse()",
        "  return 1",
        "end",
        "local function own()",
        "  parse()",
        "end",
      },
      nil,
      {
        ["/project/other.lua"] = { "parse()" },
        ["/project/unsaved.lua"] = { "local function parse() return 2 end" },
      },
      { language = "lua", file = CURRENT, row = 0, col = 6, loaded = { "/project/unsaved.lua" } }
    )

    local shown = read()

    t.eq({ "callers own" }, shown)
  end)

  t.it("names approximate callers found by searching other files", function()
    local read = make_sut({
      "local function parse()",
      "  return 1",
      "end",
      "local function own()",
      "  parse()",
      "end",
    }, nil, { ["/project/other.lua"] = { "local function load()", "  parse()", "end" } })
    local found

    read(function(values)
      found = values.callers
    end)

    t.eq({ count = 2, approximate = true, names = { "own", "load" } }, found)
  end)

  t.it("lists the functions of this script a Bash function calls, without asking a server", function()
    local read = make_sut({
      "main() { helper; ping -c1 host; send; helper; main; }",
      "send() { echo sent; }",
      "helper() { echo help; }",
    }, {
      ["textDocument/definition"] = function()
        error("the Bash server must not receive definition requests")
      end,
    }, nil, { language = "bash", file = "/project/main.sh", row = 0, col = 1 })
    local found

    read(function(values)
      found = values.callees
    end)

    t.eq({ "helper", "send" }, found)
  end)

  t.it("lists the functions of this file a function calls when no server finds definitions", function()
    local read = make_sut({
      "local function load() end",
      "local function run()",
      "  load(); print(); load()",
      "end",
    }, nil, nil, { language = "lua", file = CURRENT, row = 1, col = 6 })
    local found

    read(function(values)
      found = values.callees
    end)

    t.eq({ "load" }, found)
  end)

  t.it("counts Bash callers in the current script without asking the Bash server", function()
    local read = make_sut({
      "work() {",
      "  echo working",
      "}",
      "first() { work; work; }",
      "second() { work; }",
      "echo work",
    }, {
      ["textDocument/references"] = function()
        error("the Bash server must not receive reference requests")
      end,
    }, nil, { language = "bash", file = "/project/main.sh", row = 0, col = 1 })

    local shown = read()

    t.eq({ "callers first, second" }, shown)
  end)

  t.it("recognizes a Swift protocol requirement at the same argument labels", function()
    local read = make_sut({
      "protocol Display {",
      "    func draw(_ value: Int)",
      "}",
      "class Screen: Display {",
      "    func draw(_ value: Int) {",
      "    }",
      "}",
    }, {
      ["textDocument/definition"] = {
        uri = "file:///project/main.swift",
        range = { start = { line = 0, character = 9 } },
      },
    }, nil, { language = "swift", file = "/project/main.swift", row = 4, col = 9 })

    local shown = read()

    t.eq({ "implements Display" }, shown)
  end)

  t.it("recognizes a Swift protocol method implemented in an extension of that protocol", function()
    local read = make_sut({
      "protocol Display {",
      "    func draw()",
      "}",
      "extension Display {",
      "    func draw() {}",
      "}",
    }, {
      ["textDocument/definition"] = {
        uri = "file:///project/main.swift",
        range = { start = { line = 0, character = 9 } },
      },
    }, nil, { language = "swift", file = "/project/main.swift", row = 4, col = 9 })

    local shown = read()

    t.eq({ "implements Display" }, shown)
  end)

  t.it("counts implementations while the cursor is in a Rust trait method signature", function()
    local read = make_sut({
      "trait Display {",
      "    fn draw(",
      "        &self",
      "    );",
      "}",
      "impl Display for Screen {",
      "    fn draw(&self) {}",
      "}",
    }, {
      ["textDocument/implementation"] = {
        { uri = "file:///project/main.rs", range = { start = { line = 6, character = 7 } } },
      },
    }, nil, { language = "rust", file = "/project/main.rs", row = 1, col = 7 })

    local shown = read()

    t.eq({ "1 implementation" }, shown)
  end)

  t.it("finds a grandparent method when the intermediate base file must be shown to the server", function()
    local parent = "file:///project/parent.py"
    local base = "file:///project/base.py"
    local shown_to_server = false
    local read = make_sut({ "class Shop(Parent):", "    def pay(self):", "        return 1" }, {
      ["textDocument/definition"] = function(params)
        if params.textDocument.uri == "file:///project/shop.py" then
          return { uri = parent, range = { start = { line = 0, character = 6 } } }
        end
        if params.textDocument.uri == parent and shown_to_server then
          return { uri = base, range = { start = { line = 0, character = 6 } } }
        end
      end,
    }, {
      ["/project/parent.py"] = { "class Parent(Base):", "    pass" },
      ["/project/base.py"] = { "class Base:", "    def pay(self):", "        return 0" },
    }, {
      language = "python",
      file = "/project/shop.py",
      row = 1,
      col = 8,
      attach_file = function(_, _doc, uri)
        if uri == parent then
          shown_to_server = true
          return function()
            shown_to_server = false
          end
        end
      end,
    })

    local shown = read()

    t.eq({ "overrides Base.pay" }, shown)
  end)

  t.it("does not say an instance method overrides a static JavaScript method", function()
    local read = make_sut({
      "class Base {",
      "  static draw() {}",
      "}",
      "class Screen extends Base {",
      "  draw() {}",
      "}",
    }, {
      ["textDocument/definition"] = { uri = "file:///project/main.js", range = { start = { line = 0, character = 6 } } },
    }, nil, { language = "javascript", file = "/project/main.js", row = 4, col = 2 })

    local shown = read()

    t.eq({}, shown)
  end)

  t.it("cancels a pending request, releases its attachment and ignores a late answer", function()
    local releases, replies = 0, 0
    local pending
    local client = fake.client({ ["textDocument/references"] = {} })
    client.request = function(_, _, _, reply)
      pending = reply
      return true, 17
    end
    local cancelled
    client.cancel_request = function(_, id)
      cancelled = id
    end
    local read = make_sut(TARGET, nil, nil, {
      language = "lua",
      file = CURRENT,
      row = 0,
      col = 6,
      client = client,
      attach_file = function()
        return function()
          releases = releases + 1
        end
      end,
    })

    local cancel = read(function()
      replies = replies + 1
    end)
    cancel()
    pending(nil, { { uri = "file:///project/other.lua", range = { start = { line = 1, character = 0 } } } })

    t.eq({ 17, 1, 0 }, { cancelled, releases, replies })
  end)

  t.it("counts a Rust function called inside a macro argument", function()
    local read = make_sut({ "fn parse() -> i32 { 1 }", "fn run() {", "    assert_eq!(parse(), 1);", "}" }, {
      ["textDocument/references"] = {
        { uri = "file:///project/main.rs", range = { start = { line = 2, character = 15 } } },
      },
    }, nil, { language = "rust", file = "/project/main.rs", row = 0, col = 4 })

    local shown = read()

    t.eq({ "callers run" }, shown)
  end)

  t.it("names the Go interface a concrete method implements rather than counting it as an implementation", function()
    local read = make_sut({
      "package shop",
      "type Display interface {",
      "    Draw()",
      "}",
      "func (w Window) Draw() {}",
    }, {
      ["textDocument/implementation"] = {
        { uri = "file:///project/main.go", range = { start = { line = 2, character = 4 } } },
      },
    }, nil, { language = "go", file = "/project/main.go", row = 4, col = 16 })

    local shown = read()

    t.eq({ "implements Display" }, shown)
  end)

  t.it("does not label an unrelated helper inside an Elixir defimpl as an implementation", function()
    local read = make_sut({
      "defprotocol Display do",
      "  def draw(value)",
      "end",
      "defimpl Display, for: Screen do",
      "  def helper(), do: :ok",
      "end",
    }, {
      ["textDocument/definition"] = {
        uri = "file:///project/main.ex",
        range = { start = { line = 0, character = 12 } },
      },
    }, nil, { language = "elixir", file = "/project/main.ex", row = 4, col = 7 })

    local shown = read()

    t.eq({}, shown)
  end)
end)

make_sut = function(lines, answers, files, subject)
  subject = subject or { language = "lua", file = CURRENT, row = 0, col = 6 }
  local client = subject.client or answers and fake.client(answers)
  local document = function(path, contents)
    local source = table.concat(contents, "\n")
    local root, kind_of = blocks.parse(source, subject.language)
    return {
      file = path,
      source = source,
      root = root,
      language = subject.language,
      kind_of = kind_of,
      line = function(row)
        return contents[row + 1] or ""
      end,
    }
  end
  local doc = document(subject.file, files and files[subject.file] or lines)
  local fn = doc.root:named_descendant_for_range(subject.row, subject.col, subject.row, subject.col + 1)
  while fn and doc.kind_of(fn) ~= "function" do
    fn = fn:parent()
  end
  local reader = leaks.track(
    require("pantry.sticky-context.read.lsp").new({
      clients = function()
        return { client }
      end,
      text_of = vim.treesitter.get_node_text,
      uri_of = vim.uri_from_fname,
      attach_file = subject.attach_file,
      project_root = function()
        return "/project"
      end,
      project_files = function(_, names, reply)
        local tracked = {}
        for name in pairs(names) do
          tracked[name] = not name:match("^node_modules/")
        end
        reply(tracked)
      end,
      search = function(_, _, reply)
        reply({ "/project/other.lua" })
      end,
      loaded_files = function()
        return subject.loaded or {}
      end,
      path_of = vim.uri_to_fname,
      document = function(path, reply)
        reply(files and files[path] and document(path, files[path]))
      end,
      byte_index = vim.str_byteindex,
      utf_index = vim.str_utfindex,
    }),
    "sticky LSP reader"
  )
  return function(reply)
    if reply then
      return reader(doc, fn, reply)
    end
    local shown
    reader(doc, fn, function(values)
      shown = {}
      for index, fact in ipairs(facts.choose(values, LIMITS)) do
        shown[index] = wording.of(fact)
      end
    end)
    return shown
  end
end
