local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

local cases = {
  { "deploy.yml", { "- hosts: all" }, "yaml.ansible", "ansible.playbook" },
  { "roles/web/tasks/main.yml", { "- name: Task" }, "yaml.ansible", "ansible.tasks" },
  { ".github/workflows/ci.yml", { "jobs: {}" }, "yaml", "github.workflow" },
  { "charts/web/values-dev.yml", { "replicas: 3" }, "yaml.helm-values", "helm.values" },
  { "deployment.yaml", { "apiVersion: apps/v1", "kind: Deployment", "metadata: {}" }, "yaml", "kubernetes" },
  { "plain.yaml", { "key: value" }, "yaml", "yaml" },
  { "override/roles/web/tasks/main.yml", { "# yamlect: yaml", "- name: Task" }, "yaml", "yaml" },
  { "plain.json", { "{}" }, "json" },
}

t.describe("yamlect file detection", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("publishes each open file's type before FileType", function()
    local result = n.exec_lua(function(fixtures)
      local root = vim.fn.tempname()
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.mkdir(root .. "/charts/web", "p")
      vim.fn.writefile({ "name: web" }, root .. "/charts/web/Chart.yaml")
      require("pantry").setup({ yamlect = {} })
      local seen = {}
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev)
          seen[ev.buf] = { ev.match, vim.b[ev.buf].yamlect_type }
        end,
      })

      local opened = {}
      for _, fixture in ipairs(fixtures) do
        local path = root .. "/" .. fixture[1]
        vim.fn.mkdir(vim.fs.dirname(path), "p")
        vim.fn.writefile(fixture[2], path)
        vim.cmd.edit(vim.fn.fnameescape(path))
        opened[#opened + 1] = seen[vim.api.nvim_get_current_buf()]
      end
      return opened
    end, cases)

    for i, case in ipairs(cases) do
      t.eq({ case[3], case[4] }, result[i], case[1])
    end
  end)

  t.it("restores the original extension callbacks across replacement and disable", function()
    local result = n.exec_lua(function()
      vim.filetype.add({
        extension = {
          yml = function(path)
            return vim.fs.basename(path) == "compose.yml" and "example.compose" or "example.yaml"
          end,
          yaml = "example.other",
        },
      })
      local yamlect = require("pantry.yamlect")
      local function lookup(filename)
        return (vim.filetype.match({ filename = filename }))
      end
      yamlect.setup({ types = { ["docker-compose"] = { filetype = "yaml.first" } } })
      local before = lookup("compose.yml")

      yamlect.setup()
      local after = lookup("compose.yml")
      local enabled = yamlect.is_enabled()
      yamlect.disable()

      return {
        before,
        after,
        enabled,
        lookup("compose.yml"),
        lookup("other.yml"),
        lookup("other.yaml"),
        yamlect.is_enabled(),
      }
    end)

    t.eq(
      { "yaml.first", "yaml.docker-compose", true, "example.compose", "example.yaml", "example.other", false },
      result
    )
  end)

  t.it("runs one save check after replacement and none after disable", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      local root = vim.fn.tempname()
      vim.fn.mkdir(root .. "/.git", "p")
      local calls = 0
      local function choose_type()
        calls = calls + 1
      end
      local opts = {
        rules = function()
          return { { type = choose_type } }
        end,
      }
      yamlect.setup(opts)
      yamlect.setup(opts)
      vim.cmd.edit(vim.fn.fnameescape(root .. "/site.yml"))
      calls = 0

      vim.cmd.write()
      local while_enabled = { calls, vim.fn.exists(":Yamlect") }
      yamlect.disable()
      vim.cmd.write()

      return { while_enabled, { calls, vim.fn.exists(":Yamlect"), vim.b.yamlect_type } }
    end)

    t.eq({ { 1, 2 }, { 1, 0 } }, result)
  end)

  t.it("redecides a hidden buffer it already named with the replacement setup", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      local dir = vim.fn.tempname()
      vim.fn.mkdir(dir, "p")
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(dir .. "/compose.yml"))
      vim.api.nvim_buf_set_lines(0, 0, -1, false, { "services: {}" })
      local buf = vim.api.nvim_get_current_buf()
      vim.cmd.enew({ mods = { hide = true } })

      yamlect.setup({ types = { ["docker-compose"] = { filetype = "yaml.compose" } } })

      return { vim.bo[buf].filetype, vim.b[buf].yamlect_type, vim.bo[buf].modified }
    end)

    t.eq({ "yaml.compose", "docker-compose", true }, result)
  end)

  t.it("does not load an unloaded buffer when replacing setup", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      local dir = vim.fn.tempname()
      vim.fn.mkdir(dir, "p")
      local path = dir .. "/compose.yml"
      vim.fn.writefile({ "services: {}" }, path)
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(path))
      local buf = vim.api.nvim_get_current_buf()
      vim.cmd.enew()
      vim.cmd.bunload(tostring(buf))

      yamlect.setup({ types = { ["docker-compose"] = { filetype = "yaml.compose" } } })

      return vim.api.nvim_buf_is_loaded(buf)
    end)

    t.eq(false, result)
  end)

  t.it("keeps an extension mapping the user replaces while the jar is on", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.filetype.add({ extension = { yml = "example.new" } })

      yamlect.disable()

      return (vim.filetype.match({ filename = "new.yml" }))
    end)

    t.eq("example.new", result)
  end)

  t.it("keeps the working setup if replacement options fail validation", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup({ types = { ["docker-compose"] = { filetype = "yaml.kept" } } })

      local ok = pcall(yamlect.setup, { rules = { { type = "yaml" } } })

      return { ok, vim.filetype.match({ filename = "compose.yml" }) }
    end)

    t.eq({ false, "yaml.kept" }, result)
  end)

  t.it("opens plain YAML if facts cannot be read", function()
    local result = n.exec_lua(function()
      local stat = vim.uv.fs_stat
      local folder = vim.fn.tempname()
      vim.fn.mkdir(folder, "p")
      vim.uv.fs_stat = function(path)
        if path == folder .. "/Chart.yaml" then
          error("failed to read facts", 0)
        end
        return stat(path)
      end
      require("pantry.yamlect").setup()

      vim.cmd.edit(vim.fn.fnameescape(folder .. "/compose.yml"))

      return { vim.bo.filetype, vim.b.yamlect_type }
    end)

    t.eq({ "yaml", "yaml" }, result)
  end)
end)
