local buffer_text = require("pantry.yamlect.buffer_text")
local explanation = require("pantry.yamlect.explanation")
local hook = require("pantry.yamlect.hook")
local loader = require("pantry.yamlect.loader")
local project_editor = require("pantry.yamlect.project_editor")
local project_path = require("pantry.yamlect.project_path")
local project_prompt = require("pantry.yamlect.project_prompt")
local project_rules = require("pantry.yamlect.project_rules")
local project_text = require("pantry.yamlect.project_text")
local rules = require("pantry.yamlect.rules")
local trust = require("pantry.yamlect.trust")
local trust_file = require("pantry.yamlect.trust_file")

local M = {}

local function may_name_other(path, buf)
  return buf ~= nil and buf > 0 and not path:find("^%a[%w+.-]*://") and vim.fs.basename(path) ~= project_path.name
end

M.new = function(nvim, cfg, read_file, decide)
  local api, bo, fn, fs, uv = nvim.api, nvim.bo, nvim.fn, nvim.fs, nvim.uv
  local function canonical(path)
    return project_path.canonical(fs, uv.fs_realpath, path)
  end
  local locate_project = project_path.new({ fs = fs, realpath = uv.fs_realpath })
  local function find_project(path, facts)
    return locate_project(path, (facts or read_file(path)).root)
  end
  local read_disk = project_text.new(uv)
  local store_file = trust_file.new(fs.joinpath(fn.stdpath("state"), "pantry", "yamlect-trust.json"), uv)
  local store = trust.new({ read = store_file.read, write = store_file.write, trusted_folders = cfg.trusted_folders })
  local project = project_rules.new({
    store = store,
    catalog = cfg.catalog,
    read = read_disk,
    load = loader.load,
    compile = rules.compile,
    notice = explanation.notice,
  })
  local setup_names_other = rules.names_other(cfg.rules)
  local folders_with_project = {}
  local function project_near(path)
    local folder = fs.dirname(path)
    local near = folders_with_project[folder]
    if near == nil then
      near = find_project(path) ~= nil
      folders_with_project[folder] = near
    end
    return near
  end
  local function may_name(path, buf)
    return hook.is_yaml(path) or may_name_other(path, buf) and (setup_names_other or project_near(path))
  end

  return {
    decide = function(path, buf, override)
      if not may_name(path, buf) then
        return
      end
      local facts = read_file(path, buf)
      local found = facts.lines and bo[buf].buftype == "" and find_project(path, facts) or nil
      local compiled, status, problems = project.get(found, path)
      return decide(facts, {
        override = override,
        user = cfg.rules,
        project = compiled,
        project_info = { path = found and found.path, state = status },
        project_problems = problems,
        rule_file = found and { path = found.relative, root = found.root, lines = facts.lines },
      })
    end,
    new_editor = function(applied, decide_again, prompted_roots)
      local editor = project_editor.new({
        api = api,
        bo = bo,
        fs = fs,
        canonical = canonical,
        find_project = find_project,
        read_buffer = buffer_text.new(api, bo, nvim.iconv),
        read_disk = read_disk,
        store = store,
        rules_name = project_path.name,
        inspect = project.inspect,
        applied = applied,
        decide_again = decide_again,
        forget_projects = function()
          folders_with_project = {}
        end,
        notify = nvim.notify,
      })
      local prompt = project_prompt.new({
        api = api,
        bo = bo,
        fn = fn,
        asked = prompted_roots,
        applied = applied,
        stat = uv.fs_stat,
        canonical = canonical,
        status = project.status,
        project_at = editor.project_at,
        deny = editor.deny_project,
        view = function(root)
          nvim.cmd.sview(fn.fnameescape(fs.joinpath(root, project_path.name)))
        end,
      })
      return editor, prompt
    end,
  }
end

return M
