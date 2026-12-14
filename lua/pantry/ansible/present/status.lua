local events = require("pantry.ansible.core.events")
local ledger = require("pantry.ansible.core.ledger")
local text = require("pantry.ansible.present.text")
local words = require("pantry.ansible.present.run")

local M = {}

M.LINGER = 5

local COMPACT = 40

local ended_at = function(run)
  return run.duration and run.started + run.duration
end

local pick = function(runs, selected, now)
  local current = ledger.current(runs, selected)
  if current then
    return current
  end
  local last
  for _, run in ipairs(runs) do
    local ended = ended_at(run)
    if ended and now - ended < M.LINGER and (not last or ended > ended_at(last)) then
      last = run
    end
  end
  return last
end

local task_name = function(task)
  return task.role and (task.name:gsub("^" .. vim.pesc(task.role) .. " : ", "")) or task.name
end

local stage = function(run, compact)
  local task = run.state and events.task(run.state)
  if run.result then
    local ended = words.ended(run) .. "  " .. words.clock(run.duration)
    return { head = compact and ended:gsub("  ", " ") or ended }
  elseif run.stopping then
    return { head = "stopping" }
  elseif run.waiting then
    return { head = "password needed", short = "input" }
  elseif task then
    local step = words.step(run.state, task) or ""
    local failed = #events.failed_hosts(run.state)
    local flag = failed > 0 and ("!%d failed"):format(failed) or nil
    if compact then
      local head = table.concat(
        vim.tbl_filter(function(part)
          return part ~= ""
        end, { flag or "", step }),
        " "
      )
      return { head = head, tail = task_name(task), short = flag and ("!%d"):format(failed) or step }
    end
    return { head = step, tail = task_name(task), after = flag and "  " .. flag or "" }
  end
  local doing = run.terminal_only and "running" or "starting"
  return { head = compact and run.name .. " " .. doing or doing, short = doing }
end

local join = function(head, tail)
  return (head ~= "" and tail) and head .. " " .. tail or head .. (tail or "")
end

M.text = function(runs, selected, now, width)
  local run = pick(runs, selected, now)
  if not run then
    return ""
  end
  local others = #vim.tbl_filter(function(each)
    return each ~= run and each.result == nil
  end, runs)
  local suffix = others > 0 and (" +%d"):format(others) or ""
  local compact = width ~= nil and width < COMPACT
  local dry = run.mode == "check"
  local prefix = compact and ("#%d %s"):format(run.id, dry and "dry " or "")
    or ("ansible %s  "):format(words.title(run))
  local parts = stage(run, compact)
  local after = (parts.after or "") .. suffix
  local full = prefix .. join(parts.head, parts.tail) .. after
  if not width or text.width(full) <= width then
    return full
  end
  if parts.tail and text.width(prefix .. parts.head .. " " .. after) + 2 <= width then
    local room = width - text.width(prefix) - text.width(after)
    return prefix .. text.clip(join(parts.head, parts.tail), room) .. after
  end
  return text.clip(prefix .. (parts.short or parts.head) .. suffix, width)
end

return M
