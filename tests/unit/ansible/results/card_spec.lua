local t = require("test.testutil")
local card = require("pantry.ansible.results.present.card")
local text = require("pantry.ansible.present.text")
local eq = t.eq

local plain = function(lines)
  return vim.tbl_map(function(line)
    return type(line) == "string" and line or text.plain(line)
  end, lines)
end

local lines_of = function(...)
  return plain((card.lines(...)))
end

local detail_of = function(...)
  return plain((card.detail(...)))
end

local make_card = function(fields)
  return vim.tbl_extend("force", {
    title = "#7 site.yml",
    task = "Install fail2ban",
    source = "roles/security/tasks/fail2ban.yml:2",
    runs = 1,
    check = false,
    selected = 1,
    results = {
      { host = "bob", status = "failed", duration = 72, msg = "Could not get lock /var/lib/dpkg/lock-frontend" },
      { host = "mouse", status = "changed", duration = 61 },
      { host = "yoshimo", status = "ok", duration = 1 },
    },
  }, fields or {})
end

t.describe("ansible result card", function()
  t.it("a wide card lists each host with its status in its colour, time and first message line", function()
    local lines, legend, title = card.lines(make_card(), 80, true)

    eq({
      " roles/security/tasks/fail2ban.yml:2",
      "",
      " › bob        failed        72s   Could not get lock /var/lib/dpkg/lock-frontend",
      "   mouse      changed       61s",
      "   yoshimo    ok             1s",
    }, plain(lines))
    eq({ "changed", "PantryAnsibleChanged" }, lines[4][3])
    eq(" j/k host   Enter detail   d diff   q close ", text.plain(legend))
    eq(" #7 site.yml · Install fail2ban ", title)
  end)

  t.it("a narrow card puts the selected host's message under the hosts, wrapped", function()
    local rows, legend = card.lines(make_card(), 41, false)
    local lines = plain(rows)
    eq(" Enter detail   d diff   q close ", text.plain(legend))

    eq({ " Could not get lock", " /var/lib/dpkg/lock-frontend" }, { lines[7], lines[8] })
    eq(" › bob        failed        72s", lines[3])
  end)

  t.it("a dry run says would change", function()
    local lines = lines_of(make_card({ check = true }), 76, true)

    eq("   mouse      would change  61s", lines[4])
  end)

  t.it("the detail shows the whole message with the error output, without control sequences", function()
    local result = {
      host = "bob",
      status = "failed",
      duration = 3,
      msg = "non-zero return code",
      stderr = "\27[31mboom\27[0m\r\nline two",
    }

    local lines = detail_of(make_card({ results = { result } }), 76)

    eq({ " non-zero return code", " boom", " line two" }, { lines[5], lines[6], lines[7] })
  end)

  t.it("the detail says when a host reported no message", function()
    local lines = detail_of(make_card({ selected = 2 }), 76)

    eq(" No message reported for mouse.", lines[5])
  end)

  t.it("a task that ran more than once at the line says how often", function()
    local _, _, title = card.lines(make_card({ runs = 2 }), 76, true)

    eq(" #7 site.yml · Install fail2ban · ran 2 times ", title)
  end)

  t.it("a task name with a newline and control characters stays on one line", function()
    local _, _, title = card.lines(make_card({ task = "two\nlines\27[31m\1" }), 76, true)

    eq(" #7 site.yml · two lines ", title)
  end)

  t.it("a narrow card shows at most three lines of a long message, then an ellipsis", function()
    local result = { host = "bob", status = "failed", duration = 3, msg = ("word "):rep(1000) }

    local lines = lines_of(make_card({ results = { result } }), 43, false)

    eq(7, #lines)
    t.matches("…$", lines[7])
  end)

  t.it("the detail gives its legend apart from the message, so it stays in view", function()
    local _, legend = card.detail(make_card(), 76)

    eq(" d diff   q back ", text.plain(legend))
  end)
end)
