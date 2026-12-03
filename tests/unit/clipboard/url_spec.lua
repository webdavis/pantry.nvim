local t = require("test.testutil")
local copy = require("pantry.clipboard.url").url
local eq = t.eq

local make_sut = function(line, col)
  return {
    cursor = { 1, col or line:find("http") - 1 },
    read_line = function()
      return line
    end,
  }
end

t.describe("clipboard URL", function()
  t.it("copies the URL under the cursor", function()
    local line = "see (https://example.com/a?b=1&c=2#top), or http://localhost:8080/x."

    local first = copy.text(make_sut(line, 12))
    local second = copy.text(make_sut(line, 50))

    eq("https://example.com/a?b=1&c=2#top", first)
    eq("http://localhost:8080/x", second)
  end)

  t.it("reports a miss outside a URL", function()
    local ctx = make_sut("see https://example.com/a", 1)

    local result = { copy.text(ctx) }

    eq({ nil, "no URL under the cursor" }, result)
  end)

  t.it("keeps closing punctuation only when the URL opened it", function()
    local cases = {
      { "read https://en.wikipedia.org/wiki/Foo_(bar) first", "https://en.wikipedia.org/wiki/Foo_(bar)" },
      { "(see https://en.wikipedia.org/wiki/Foo_(bar)).", "https://en.wikipedia.org/wiki/Foo_(bar)" },
      { "(see https://example.com/a)", "https://example.com/a" },
      { "see https://example.com/a[1] now", "https://example.com/a[1]" },
      { "[see https://example.com/a]", "https://example.com/a" },
      { "see https://example.com/{id} now", "https://example.com/{id}" },
      { "{see https://example.com/a}", "https://example.com/a" },
    }

    for _, case in ipairs(cases) do
      local url = copy.text(make_sut(case[1]))

      eq(case[2], url)
    end
  end)

  t.it("returns the range of the URL", function()
    local ctx = make_sut("(see https://example.com/a).")

    local _, _, range = copy.text(ctx)

    eq({ from = { 1, 5 }, to = { 1, 25 }, regtype = "v" }, range)
  end)
end)
