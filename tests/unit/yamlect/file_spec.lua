local t = require("test.testutil")
local comment = require("pantry.yamlect.comment")

local function make_sut(entries, lines)
  return require("pantry.yamlect.file").new({
    fs = vim.fs,
    header_line = comment.is_header,
    stat = function(path)
      local kind = entries[path]
      return kind and { type = kind }
    end,
    read_lines = function(_, first, last)
      return vim.list_slice(lines, first + 1, last)
    end,
  })
end

t.describe("yamlect file facts", function()
  t.it("uses the nearest root marker, even below a Git worktree marker", function()
    local read = make_sut({ ["/repo/.git"] = "file", ["/repo/ops/ansible.cfg"] = "file" })

    local file = read("/repo/ops/playbooks/site.yml", -1)

    t.eq({ "/repo/ops", "playbooks/site.yml", true }, { file.root, file.path, file.ansible_project })
  end)

  t.it("describes the nearest chart relative to the project root", function()
    local read = make_sut({
      ["/repo/.git"] = "directory",
      ["/repo/Chart.yaml"] = "file",
      ["/repo/charts/web/Chart.yaml"] = "file",
    })

    local nested = read("/repo/charts/web/values.yaml")
    local top = read("/repo/values.yml")

    t.eq({ "charts/web", "." }, { nested.chart_root, top.chart_root })
  end)

  t.it("preserves environment references that are literal path components", function()
    local read = make_sut({ ["/repo/.git"] = "file", ["/repo/$HOME/Chart.yaml"] = "file" })

    local file = read("/repo/$HOME/values-$HOME.yml")

    t.eq({ "$HOME/values-$HOME.yml", "$HOME" }, { file.path, file.chart_root })
  end)

  t.it("keeps a directive after 200 leading comments but stops at content", function()
    local lines = {}
    for i = 1, 200 do
      lines[i] = "# header"
    end
    lines[201] = "# yamlect: kubernetes"
    lines[202] = "name: my object"
    lines[203] = "# yamlect: helm.values"
    local read = make_sut({}, lines)

    local decide = require("pantry.yamlect.decision").new({
      catalog = assert(require("pantry.yamlect.catalog").new()),
      read_comment = comment.read,
      detect_builtin = require("pantry.yamlect.builtin").detect,
    })
    local result = decide(read("/repo/compose.yml", 1), {})

    t.eq("kubernetes", result.type)
  end)

  t.it("finds Ansible markers at the root, not in a file's subdirectory", function()
    local read = make_sut({
      ["/repo/.git"] = "directory",
      ["/repo/ops/roles"] = "directory",
      ["/repo/third_party/.git"] = "directory",
      ["/repo/third_party/.config/ansible-lint.yml"] = "file",
    })

    t.eq(false, read("/repo/ops/tasks/main.yml").ansible_project)
    t.eq(true, read("/repo/third_party/tasks/main.yml").ansible_project)
  end)

  t.it("supplies only the file name when there is no root", function()
    local read = make_sut({ ["/elsewhere/Chart.yaml"] = "file" })

    local file = read("/elsewhere/tasks/values.yml")

    t.eq({ path = "values.yml", ansible_project = false }, file)
  end)

  t.it("omits lines for lookups without a buffer", function()
    local read = make_sut({})

    t.eq(nil, read("/files/site.yml", -1).lines)
    t.eq(nil, read("/files/site.yml").lines)
  end)

  t.it("reads at most the first 200 lines from an editor buffer", function()
    local lines = {}
    for i = 1, 201 do
      lines[i] = "line " .. i
    end
    local read = make_sut({}, lines)

    local file = read("/files/site.yml", 1)

    t.eq({ 200, "line 1", "line 200" }, { #file.lines, file.lines[1], file.lines[200] })
  end)
end)
