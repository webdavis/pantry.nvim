local events = require("pantry.ansible.core.events")
local style = require("pantry.ansible.present.style")
local text = require("pantry.ansible.present.text")
local words = require("pantry.ansible.present.run")

local M = {}

local COUNTS = { "running", "ok", "changed", "failed", "skipped", "unreachable" }
local GAP = { "  ·  ", style.DIM }

M.title = function(run)
  local parts = { "ansible", ("#%d %s"):format(run.id, run.name) }
  if run.mode == "check" then
    parts[#parts + 1] = "dry run"
  end
  return " " .. table.concat(parts, " · ") .. " "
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

local recap = function(live)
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

local second_row = function(run)
  local live = run.state
  local task = live and events.task(live)
  if run.result then
    if live and live.summary then
      return recap(live)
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
  local left, right = second_row(run)
  return {
    text.row(first_row(run), { { words.elapsed(run, now), style.DIM } }, width),
    text.row(left, right, width),
  }
end

local LEGEND = {
  output = {
    { "i", "type" },
    { "<C-\\><C-n>", "normal" },
    { "tab", "runs" },
    { "x", "stop" },
    { "r", "rerun" },
    { "q", "hide" },
  },
  list = { { "j/k", "pick" }, { "tab", "output" }, { "x", "stop" }, { "r", "rerun" }, { "q", "hide" } },
}
local DROPPED_FIRST = { r = 1, x = 2, ["<C-\\><C-n>"] = 3 }

-- The keys of the focused pane as chunks for the frame's footer, without rerun, stop, then normal when they do not fit.
M.legend = function(width, pane)
  local items = LEGEND[pane]
  for drop = 1, 3 do
    local chunks = style.legend(items, "FloatFooter")
    if text.width(text.plain(chunks)) <= width then
      return chunks
    end
    items = vim.tbl_filter(function(item)
      return DROPPED_FIRST[item[1]] ~= drop
    end, items)
  end
  return text.clip_chunks(style.legend(items, "FloatFooter"), width)
end

return M
