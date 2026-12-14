local t = require("test.testutil")
local catalog = require("pantry.yamlect.catalog")
local hook = require("pantry.yamlect.hook")
local ownership = require("pantry.yamlect.ownership")
local session = require("pantry.yamlect.session")

local function make_sut(decide)
  local names, b, bo = { "/project/inventory/production" }, { {} }, { { filetype = "yaml.ansible" } }
  local api = {
    nvim_buf_is_loaded = function()
      return true
    end,
    nvim_buf_get_name = function(buf)
      return names[buf]
    end,
    nvim_set_option_value = function(name, value, opts)
      bo[opts.buf][name] = value
    end,
  }
  local sut = session.new({
    api = api,
    new_ownership = function()
      return ownership.new(api, b, bo)
    end,
    is_yaml = hook.is_yaml,
    own_filetype = function()
      return "conf"
    end,
    catalog = assert(catalog.new()),
    changed = function() end,
    decide = decide,
  })
  return sut, b, bo
end

t.describe("yamlect session", function()
  t.it("leaves a file that is not YAML alone when detection fails", function()
    local sut = make_sut(function()
      error("broken", 0)
    end)

    local filetypes = { sut.detect("/project/init.lua"), sut.detect("/project/deploy.yml") }

    t.eq({ nil, "yaml" }, filetypes)
  end)

  t.it("gives the file back its own filetype when an override finds no rule that still names it", function()
    local named = { type = "ansible.inventory", filetype = "yaml.ansible" }
    local sut, b, bo = make_sut(function()
      return named
    end)
    local _, publish = sut.detect("/project/inventory/production", 1)
    publish(1)
    named = nil

    sut.reset(1)

    t.eq({ nil, nil, "conf" }, { b[1].yamlect_type, sut.get(1), bo[1].filetype })
  end)
end)
