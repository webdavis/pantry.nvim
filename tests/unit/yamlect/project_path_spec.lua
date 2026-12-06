local t = require("test.testutil")

local function make_sut(paths)
  return require("pantry.yamlect.project_path").new({
    fs = vim.fs,
    realpath = function(path)
      if paths[path] then
        return paths[path]
      end
      return nil, "not found", "ENOENT"
    end,
  })
end

t.describe("yamlect project discovery", function()
  t.it("uses the nearest rules folder but identifies the rules file by its real path", function()
    local locate = make_sut({
      ["/repo/.yamlect.lua"] = "/real/repo/.yamlect.lua",
      ["/repo/infra/.yamlect.lua"] = "/real/repo/infra/.yamlect.lua",
    })

    local project = locate("/repo/infra/ops/deploy.yml", "/repo")

    t.eq({ "/repo/infra", "/real/repo/infra/.yamlect.lua" }, { project.root, project.path })
  end)

  t.it("does not inherit rules above the nearest project marker", function()
    local locate = make_sut({
      ["/repo/.yamlect.lua"] = "/repo/.yamlect.lua",
    })

    local project = locate("/repo/vendor/ops/deploy.yml", "/repo/vendor")

    t.eq(nil, project)
  end)

  t.it("reports an inaccessible rules candidate instead of falling back to an ancestor", function()
    local locate = require("pantry.yamlect.project_path").new({
      fs = vim.fs,
      realpath = function(path)
        if path == "/repo/ops/.yamlect.lua" then
          return nil, "permission denied", "EACCES"
        end
        return "/repo/.yamlect.lua"
      end,
    })

    local project = locate("/repo/ops/deploy.yml", "/repo")

    t.eq({ "/repo/ops/.yamlect.lua", "permission denied" }, { project.path, project.problem })
  end)
end)
