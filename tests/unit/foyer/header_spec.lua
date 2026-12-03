local t = require("test.testutil")
local eq = t.eq

t.describe("foyer header", function()
  local texts = function(lines)
    return vim.tbl_map(function(line)
      return table.concat(vim.tbl_map(function(segment)
        return segment[1]
      end, line))
    end, lines)
  end

  local dotfiles = {
    folder = "dotfiles",
    path = "~/workspaces/Ivy/webdavis/dotfiles",
    branch = "main",
    tracking = { ahead = 0, behind = 2 },
    commit = { age = 1200, subject = "Merge pull request #171" },
  }

  t.it("the header shows the folder and its path, then the branch, the remote and the last commit", function()
    eq({
      "  dotfiles   ~/workspaces/Ivy/webdavis/dotfiles",
      "   main   ↑0 ↓2   last commit 20 min ago · Merge pull request #171",
    }, texts(require("pantry.foyer.header").lines(dotfiles, 74)))
  end)

  t.it("outside a repository the header is the folder and its path", function()
    eq({ "  notes   ~/notes" }, texts(require("pantry.foyer.header").lines({ folder = "notes", path = "~/notes" }, 74)))
  end)

  t.it("a branch with no remote and no commit is drawn alone", function()
    eq(
      "   main ",
      texts(require("pantry.foyer.header").lines({ folder = "new", path = "~/new", branch = "main" }, 74))[2]
    )
  end)

  t.it("a narrow header cuts the path from the left and the subject from the end", function()
    eq({
      "  dotfiles   …aces/Ivy/webdavis/dotfiles",
      "   main   ↑0 ↓2   last commit 20 min ag…",
    }, texts(require("pantry.foyer.header").lines(dotfiles, 40)))
  end)

  t.it("a last commit with no known age shows only its subject", function()
    local header = { folder = "new", path = "~/new", branch = "main", commit = { subject = "First" } }
    eq("   main    last commit · First", texts(require("pantry.foyer.header").lines(header, 74))[2])
  end)
end)
