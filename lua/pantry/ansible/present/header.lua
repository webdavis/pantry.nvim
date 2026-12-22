local events = require("pantry.ansible.core.events")
local style = require("pantry.ansible.present.style")
local text = require("pantry.ansible.present.text")
local words = require("pantry.ansible.present.run")

local M = {}

local COUNTS = { "running", "ok", "changed", "failed", "skipped", "unreachable" }
local GAP = { "  ·  ", style.DIM }

M.title = function(run, width)
  local prefix = (" Ansible · #%d "):format(run.id)
  local suffix = run.mode == "check" and " · dry run " or " "
  local name = width and text.clip(run.name, width - text.width(prefix .. suffix)) or run.name
  return prefix .. name .. suffix
end

local state = function(run)
  if run.result then
    return { run.result == "done" and "done" or words.outcome(run), style.result(run.result) }
  elseif run.stopping then
    return { "stopping", style.CHANGED }
  elseif run.waiting then
    return { "input needed", style.CHANGED }
  elseif run.terminal_only or (run.state and events.task(run.state)) then
    return { "running", style.RUNNING }
  end
  return { "starting", style.RUNNING }
end

local first_row = function(run)
  local chunks = { state(run) }
  local live = run.state
  if run.result or not live then
    return chunks
  end
  local failed = #events.failed_hosts(live)
  if failed > 0 then
    vim.list_extend(
      chunks,
      { GAP, { ("%d %s failed"):format(failed, failed == 1 and "host" or "hosts"), style.FAILED } }
    )
  end
  if live.play then
    vim.list_extend(chunks, { GAP, { live.play, style.DIM } })
  end
  return chunks
end

local counted = function(counts, names)
  local chunks = {}
  for _, name in ipairs(names) do
    if (counts[name] or 0) > 0 then
      vim.list_extend(
        chunks,
        { { #chunks > 0 and "  " or "" }, { ("%d %s"):format(counts[name], name), style.status(name) } }
      )
    end
  end
  return chunks
end

local recap = function(live, width)
  local summary = live.summary
  local trouble = summary.failed + summary.unreachable > 0
  local names = {}
  for name, outcome in pairs(summary.hosts) do
    if not trouble or outcome ~= "ok" then
      names[#names + 1] = name
    end
  end
  table.sort(names)
  local counts = counted(summary, { "ok", "failed", "unreachable" })
  if not names[1] then
    return { { "No hosts", style.DIM } }, counts
  end
  if not trouble and #names * 3 <= width then
    local hosts = table.concat(names, ", ")
    if text.width(hosts) + text.width(text.plain(counts)) + 2 <= width then
      return { { hosts, style.HEADING } }, counts
    end
  end
  local first = names[1]
  local chunks = { { first, trouble and style.FAILED or style.HEADING } }
  if #names > 1 then
    chunks[#chunks + 1] = { " +" .. (#names - 1), style.DIM }
  end
  local task = live.failed[first]
  if trouble and type(task) == "string" then
    vim.list_extend(chunks, { GAP, { task, style.HEADING } })
  end
  return chunks, counts
end

local second_row = function(run, width)
  local live = run.state
  local task = live and events.task(live)
  if run.result then
    if live and live.summary then
      return recap(live, width)
    end
    if not live then
      return {}, {}
    end
    return { { run.terminal_only and "Terminal only" or "No recap", style.DIM } }, {}
  elseif run.waiting then
    return { { "Waiting for a password" } }, {}
  elseif task then
    local step = words.step(live, task)
    local name = { task.name, style.HEADING }
    local left = step and { { step .. "  ", style.DIM }, name } or { name }
    return left, counted(events.counts(live), COUNTS)
  elseif run.terminal_only then
    return { { "Terminal only", style.DIM } }, {}
  end
  return { { "Waiting for the first task", style.DIM } }, {}
end

-- Two styled lines: how the run goes, with its time on the right, then its task and that task's hosts, or the recap.
M.lines = function(run, now, width)
  local left, right = second_row(run, width)
  return {
    text.row(first_row(run), { { words.elapsed(run, now), style.DIM } }, width),
    text.row(left, right, width),
  }
end

M.legend = function(width, pane, help)
  local list = pane == "list"
  local keys = { { "Tab", list and "output" or "runs" }, { "?", help and "back" or "keys" }, { "q", "hide" } }
  if list and width >= 41 then
    table.insert(keys, 1, { "j/k", "pick" })
  end
  return text.clip_chunks(style.legend(keys), width)
end

M.help = function(pane, run)
  local navigation = pane == "list" and { { "j/k", "pick" }, { "Enter", "output" } }
    or run.result and { { "j/k", "scroll" }, { "/", "find" } }
    or { { "i", "type" }, { "<C-\\><C-n>", "normal" } }
  local action = run.result and { "r", "rerun" } or { "x", "stop" }
  return { style.legend(navigation), style.legend({ action }) }
end

return M
