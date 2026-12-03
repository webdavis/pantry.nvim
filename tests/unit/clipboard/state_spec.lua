local t = require("test.testutil")
local Clipboard = require("tests.helpers.clipboard")
local copies = require("pantry.clipboard.state")
local eq = t.eq

local url_in = function(line)
  local buf = Clipboard.buffer({ line })
  return copies.url.text({ buf = buf, cursor = { 1, line:find("http") - 1 } })
end

t.describe("clipboard state", function()
  Clipboard.wipe_buffers_after_each()

  t.after_each(function()
    vim.fn.histdel(":")
    vim.fn.setreg("/", "")
  end)

  t.it("command copies the last command, or says there is none", function()
    local copy = copies.command
    vim.fn.histdel(":")

    eq({ nil, "no command yet" }, { copy.text({}) })
    vim.fn.histadd(":", "set number")
    eq("set number", copy.text({}))
  end)

  t.it("search copies the last search pattern, or says there is none", function()
    local copy = copies.search
    vim.fn.setreg("/", "")

    eq({ nil, "no search yet" }, { copy.text({}) })
    vim.fn.setreg("/", [[\<jar\>]])
    eq([[\<jar\>]], copy.text({}))
  end)

  t.it("cwd copies the working directory", function()
    eq(vim.fn.getcwd(), copies.cwd.text({}))
  end)

  t.it("url copies the URL under the cursor, or says there is none", function()
    local copy = copies.url
    local buf = Clipboard.buffer({ "see (https://example.com/a?b=1&c=2#top), or http://localhost:8080/x." })

    eq("https://example.com/a?b=1&c=2#top", (copy.text({ buf = buf, cursor = { 1, 12 } })))
    eq("http://localhost:8080/x", (copy.text({ buf = buf, cursor = { 1, 50 } })))
    eq({ nil, "no URL under the cursor" }, { copy.text({ buf = buf, cursor = { 1, 1 } }) })
  end)

  t.it("url keeps a closing parenthesis that was opened inside the URL", function()
    eq("https://en.wikipedia.org/wiki/Foo_(bar)", (url_in("read https://en.wikipedia.org/wiki/Foo_(bar) first")))
    eq("https://en.wikipedia.org/wiki/Foo_(bar)", (url_in("(see https://en.wikipedia.org/wiki/Foo_(bar)).")))
    eq("https://example.com/a", (url_in("(see https://example.com/a)")))
  end)

  t.it("url keeps a closing square bracket or brace that was opened inside the URL", function()
    eq("https://example.com/a[1]", (url_in("see https://example.com/a[1] now")))
    eq("https://example.com/a", (url_in("[see https://example.com/a]")))
    eq("https://example.com/{id}", (url_in("see https://example.com/{id} now")))
    eq("https://example.com/a", (url_in("{see https://example.com/a}")))
  end)

  t.it("url says where the URL it copied sits", function()
    local range = { from = { 1, 5 }, to = { 1, 25 }, regtype = "v" }

    eq({ "https://example.com/a", nil, range }, { url_in("(see https://example.com/a).") })
  end)
end)
