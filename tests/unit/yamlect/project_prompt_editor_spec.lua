local t = require("test.testutil")
local prompt = require("pantry.yamlect.project_prompt")
local trust = require("pantry.yamlect.trust")

local function make_sut(opts)
  local project = { path = "/repo/.yamlect.lua", root = "/repo" }
  local text, saved = "return {}", ""
  local store = trust.new({
    read = function()
      return saved
    end,
    write = function(contents)
      saved = contents
      return true
    end,
  })
  local confirm, viewed = {}, {}
  local ask = prompt.new({
    api = {
      nvim_buf_get_name = function()
        return "/repo/deploy.yml"
      end,
      nvim_list_uis = function()
        return opts.headless and {} or { {} }
      end,
    },
    bo = { { buftype = "" } },
    fn = {
      mode = function()
        return "n"
      end,
      reg_recording = function()
        return opts.recording or ""
      end,
      strtrans = vim.fn.strtrans,
      confirm = function(message, choices, default)
        confirm[#confirm + 1] = { message, choices, default }
        return opts.choice or default
      end,
    },
    asked = {},
    applied = function()
      return { root = project.root, project = { state = store.status(project.path, text) } }
    end,
    stat = function()
      return not opts.missing and { type = "file" } or nil
    end,
    canonical = function(path)
      return path
    end,
    project_at = function()
      return project
    end,
    status = function(found)
      return store.status(found.path, text)
    end,
    view = function(root)
      viewed[#viewed + 1] = root
    end,
    deny = function(found)
      return store.deny(found.path)
    end,
  })
  return ask, confirm, viewed, function()
    return store.status(project.path, text)
  end
end

t.describe("yamlect project prompt in the editor", function()
  for _, case in ipairs({
    { "without a UI", { headless = true } },
    { "during a recording", { recording = "a" } },
    { "for a missing file", { missing = true } },
  }) do
    t.it("does not call confirm " .. case[1], function()
      local ask, confirmations = make_sut(case[2])

      ask(1)

      t.eq({}, confirmations)
    end)
  end

  t.it("persists the Deny selection for the displayed path", function()
    local ask, _, _, status = make_sut({ choice = 3 })

    ask(1)

    t.eq("denied", status())
  end)

  t.it("opens the rules when the user chooses View", function()
    local ask, _, viewed = make_sut({ choice = 2 })

    ask(1)

    t.eq({ "/repo" }, viewed)
  end)

  t.it("uses Ignore as the default and does not grant trust", function()
    local ask, confirmations, _, status = make_sut({})

    ask(1)

    local message = "yamlect: Found untrusted project rules. To enable them, choose (v)iew then run `:Yamlect trust`:\n"
    t.eq({ { message .. "/repo/.yamlect.lua", "&ignore\n&view\n&deny", 1 } }, confirmations)
    t.eq("untrusted", status())
  end)
end)
