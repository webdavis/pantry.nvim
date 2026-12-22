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
    return { words.outcome(run), style.result(run.result) }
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
    vim.list_extend(chunks, { GAP, { live.play } })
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

-- Each host's outcome on the left and the counts on the right, or only the counts when the hosts do not fit.
local recap = function(summary, width)
  local names = vim.tbl_keys(summary.hosts or {})
  table.sort(names)
  local chunks = {}
  for _, name in ipairs(names) do
    local outcome = summary.hosts[name]
    vim.list_extend(chunks, { { #chunks > 0 and "   " or "" }, { name .. " " }, { outcome, style.status(outcome) } })
  end
  local counts = counted(summary, { "ok", "failed", "unreachable" })
  if text.width(text.plain(chunks)) + text.width(text.plain(counts)) + 2 > width then
    return counts, {}
  end
  return chunks, counts
end

local second_row = function(run, width)
  local live = run.state
  local task = live and events.task(live)
  if run.result then
    if live and live.summary then
      return recap(live.summary, width)
    end
    return { { run.terminal_only and "Terminal only" or "No recap", style.DIM } }, {}
  elseif run.waiting then
    return { { "Waiting for a password" } }, {}
  elseif task then
    local step = words.step(live, task)
    local left = step and { { step .. "  ", style.DIM }, { task.name } } or { { task.name } }
    return left, counted(events.counts(live), COUNTS)
  elseif run.terminal_only then
    return { { "Terminal only", style.DIM } }, {}
  end
  return {}, {}
end

-- Two styled lines: how the run goes, with its time on the right, then its task and that task's hosts, or the recap.
M.lines = function(run, now, width)
  local left, right = second_row(run, width)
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
