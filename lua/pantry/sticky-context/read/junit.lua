local report_time = require("pantry.sticky-context.read.report_time")

local M = {}

local ENTITIES = { lt = "<", gt = ">", amp = "&", apos = "'", quot = '"' }
local SKIP = { ["<!--"] = "-->", ["<![CDATA["] = "]]>", ["<?"] = "?>" }

local function tag_end(xml, from)
  local at = from
  while true do
    local index, _, mark = xml:find("(['\">])", at)
    if not index or mark == ">" then
      return index
    end
    local quoted = xml:find(mark, index + 1, true)
    if not quoted then
      return nil
    end
    at = quoted + 1
  end
end

local function tags(xml)
  local at = 1
  return function()
    while true do
      local first = xml:find("<", at, true)
      if not first then
        return nil
      end
      local finish
      for prefix, suffix in pairs(SKIP) do
        if xml:sub(first, first + #prefix - 1) == prefix then
          local _, last = xml:find(suffix, first + #prefix, true)
          if not last then
            return nil
          end
          finish = last
          break
        end
      end
      if finish then
        at = finish + 1
      else
        local start, name_end, closing, name = xml:find("<(/?)([%a_][%w_.:-]*)", first)
        local last = start == first and tag_end(xml, name_end + 1)
        if not last then
          return nil
        end
        at = last + 1
        local attrs = xml:sub(name_end + 1, last - 1)
        return name, closing == "/", attrs:sub(-1) == "/", attrs, first, last
      end
    end
  end
end

M.new = function(deps)
  local function decode(text)
    local decoded = text:gsub("&([#%w]+);", function(entity)
      local hex, decimal = entity:match("^#x(%x+)$"), entity:match("^#(%d+)$")
      local point = hex and tonumber(hex, 16) or tonumber(decimal)
      if point and point > 0 and point <= 0x10FFFF and (point < 0xD800 or point > 0xDFFF) then
        return deps.char(point)
      end
      return ENTITIES[entity]
    end)
    return decoded
  end

  local function attributes(text)
    local attrs = {}
    for key, _, value in text:gmatch("([%w_.:-]+)%s*=%s*(['\"])(.-)%2") do
      attrs[key] = decode(value)
    end
    return attrs
  end

  return function(xml, modified)
    local stack = { { time = modified } }
    local records = {}
    local test, problem
    for name, closing, empty, raw, first, last in tags(xml) do
      local parent = stack[#stack]
      if closing then
        if parent.name ~= name then
          return {}
        end
        stack[#stack] = nil
        if problem and problem.depth == #stack then
          local body = xml:sub(problem.start, first - 1)
          test.message = body:match("^%s*<!%[CDATA%[(.*)%]%]>%s*$") or decode(body)
          problem = nil
        end
      end
      if not closing and name == "testcase" and not test then
        local attrs = attributes(raw)
        local busted_line = attrs.classname and attrs.classname:match("_lua:(%d+)$")
        local time = report_time.iso(attrs.timestamp)
        if not time and busted_line then
          local utc = attrs.timestamp or parent.timestamp
          time = utc and report_time.iso(utc .. "Z")
        end
        test = {
          name = attrs.name,
          file = attrs.file or parent.file,
          class = attrs.classname,
          line = tonumber(attrs.line or busted_line),
          time = time or parent.time,
          status = "passed",
        }
      elseif test and not closing and parent.name == "testcase" then
        if name == "failure" or name == "error" then
          test.status = "failed"
          test.message = attributes(raw).message
          if not (test.message or empty) then
            problem = { start = last + 1, depth = #stack }
          end
        elseif name == "skipped" and test.status ~= "failed" then
          test.status = "skipped"
        end
      end
      if test and name == "testcase" and (closing or empty) then
        if test.name then
          records[#records + 1] = test
        end
        test = nil
      end
      if not (closing or empty) then
        local attrs = (name == "testsuite" or name == "testsuites") and attributes(raw) or {}
        stack[#stack + 1] = {
          name = name,
          file = attrs.file or parent.file,
          timestamp = attrs.timestamp or parent.timestamp,
          time = report_time.iso(attrs.timestamp) or parent.time,
        }
      end
    end
    return #stack == 1 and records or {}
  end
end

return M
