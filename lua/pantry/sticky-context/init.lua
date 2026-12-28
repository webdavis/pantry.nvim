local blocks = require("pantry.blocks")
local treesitter = require("pantry.treesitter")
local work_window = require("pantry.work_window")
local header = require("pantry.sticky-context.present.header")
local facts = require("pantry.sticky-context.core.facts")
local focus = require("pantry.focus")
local path = require("pantry.sticky-context.present.path")
local Dials = require("pantry.sticky-context.core.dials")
local keys = require("pantry.keys")
local lines = require("pantry.sticky-context.core.lines")
local tab_stops = require("pantry.sticky-context.core.tab_stops")
local pins = require("pantry.sticky-context.core.pins")
local placing = require("pantry.sticky-context.present.placing")
local Breakpoints = require("pantry.sticky-context.read.breakpoints")
local Covered = require("pantry.sticky-context.read.covered")
local ScreenRows = require("pantry.sticky-context.read.screen_rows")
local SearchMatches = require("pantry.sticky-context.read.search_matches")
local wording = require("pantry.sticky-context.present.wording")
local fact_row = require("pantry.sticky-context.present.fact_row")
local calls = require("pantry.sticky-context.read.calls")
local colours = require("pantry.sticky-context.read.colours")
local views = require("pantry.sticky-context.core.views")
local short_window = require("pantry.sticky-context.core.short_window")
local Memory = require("pantry.sticky-context.read.memory")
local Git = require("pantry.sticky-context.read.git")
local Idle = require("pantry.sticky-context.read.idle")
local Redraws = require("pantry.sticky-context.read.redraws")
local Unlocked = require("pantry.sticky-context.read.unlocked")
local defer = require("pantry.defer")(vim.defer_fn)

local M = {}

local defaults = {
  height = 4,
  limits = { nesting = 5, complexity = 12, exits = 6, arguments = 5, commits = 5, coverage = 80 },
  remember = false,
  history = false,
  icons = true,
  heights = {},
  keys = {
    fewer = "<M-->",
    more = "<M-=>",
    previous_view = "<M-_>",
    next_view = "<M-+>",
    peek = "<M-0>",
    copy_path = "<leader>ys",
    click = "<LeftMouse>",
  },
}
local config = defaults
local augroup
local dials
local coverage
local test_reports, new_test_reports
local keymaps = keys.new()
local Draw = require("pantry.sticky-context.draw")
local draw = Draw.new()

local TEETH_ROWS = 1
-- The row of facts above the teeth covers a line of the window, as the teeth do.
local FACT_ROWS = 1

local memory = Memory.new(vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "sticky-context.json"), {
  open = io.open,
  mkdir = function(dir)
    vim.fn.mkdir(dir, "p")
  end,
  mkstemp = vim.uv.fs_mkstemp,
  write = vim.uv.fs_write,
  close = vim.uv.fs_close,
  rename = vim.uv.fs_rename,
  unlink = vim.uv.fs_unlink,
})

local run_process = function(command, options, done)
  local ok, process = pcall(vim.system, command, options, vim.schedule_wrap(done))
  if not ok then
    return done({ code = -1 })
  end
  return function()
    if not process:is_closing() then
      process:kill(15)
    end
  end
end

local unlocked = Unlocked.new(defer)
local refresh, refresh_visible
local reports_after_rest
local git = Idle.new({
  read = Git.new({
    run = run_process,
    text = function(request)
      local buf = request.buf
      if vim.api.nvim_buf_is_loaded(buf) and vim.api.nvim_buf_get_changedtick(buf) == request.tick then
        local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        return table.concat(lines, "\n") .. (vim.bo[buf].endofline and "\n" or "")
      end
    end,
    diff = function(committed, current)
      return vim.text.diff(committed, current, { result_type = "indices" })
    end,
    find_function = function(text, request, ...)
      return blocks.find_function(text, treesitter.parser(request.buf):lang(), ...)
    end,
  }),
  defer = defer,
  changed = function(win)
    refresh(win)
  end,
})

local history_of = function(win, buf, scope, cursor)
  local file = scope.kind == "function" and vim.api.nvim_buf_get_name(buf)
  if not file or file == "" or vim.bo[buf].buftype ~= "" then
    git.forget(win)
    return nil
  end
  local tick = vim.api.nvim_buf_get_changedtick(buf)
  local key = ("%d:%d:%d:%d:%s"):format(buf, tick, scope.line, scope.last, file)
  return git.get(win, key, {
    buf = buf,
    tick = tick,
    first = scope.line,
    last = scope.last,
    dir = vim.fs.dirname(file),
    name = vim.fs.basename(file),
  }, ("%d:%d"):format(cursor[1], cursor[2]), buf, tick)
end

local source
local values_of = function(...)
  source = source
    or require("pantry.sticky-context.read.source").new({
      tree = blocks.tree,
      text_of = vim.treesitter.get_node_text,
      diagnostics = function(buf)
        return vim.diagnostic.get(buf, { enabled = true })
      end,
    })
  return source(...)
end

local last_pattern, last_case, last_magic, last_overlaps
local search_dirty = false
local observe_search_pattern = function()
  local pattern, case, magic, overlaps
  if vim.o.hlsearch and vim.v.hlsearch == 1 then
    local current = vim.fn.getreg("/")
    if current ~= "" then
      pattern = current
      case = vim.o.ignorecase and (vim.o.smartcase and "smart" or "ignore") or "exact"
      magic = vim.o.magic
      overlaps = not vim.o.cpoptions:find("c", 1, true)
    end
  end
  if pattern ~= last_pattern or case ~= last_case or magic ~= last_magic or overlaps ~= last_overlaps then
    last_pattern, last_case, last_magic, last_overlaps = pattern, case, magic, overlaps
    search_dirty = true
  end
  return pattern
end

local breakpoints_of = Breakpoints.new({ sign_getplaced = vim.fn.sign_getplaced })
local search_matches_of = SearchMatches.new({
  pattern = observe_search_pattern,
  win_call = vim.api.nvim_win_call,
  search = vim.fn.search,
  line = vim.fn.line,
  now = vim.uv.hrtime,
})

local file_of = function(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  return name ~= "" and name or buf
end

local with_text = function(buf, chain)
  for _, scope in ipairs(chain) do
    scope.text = vim.api.nvim_buf_get_lines(buf, scope.line - 1, scope.line, false)[1]
  end
  return chain
end

local copy_path = function()
  local buf = vim.api.nvim_get_current_buf()
  local chain, steps = blocks.chain(buf, vim.api.nvim_win_get_cursor(0), true)
  local found = steps and path.jq(steps) or path.of(with_text(buf, chain))
  if found == "" then
    return
  end
  vim.fn.setreg("+", found)
  vim.api.nvim_echo({ { found } }, false, {})
end

local rows_between = function(win, from, to)
  return vim.api.nvim_win_call(win, function()
    local rows = 0
    local line = from
    while line < to do
      local fold_end = vim.fn.foldclosedend(line)
      line = (fold_end == -1 and line or fold_end) + 1
      rows = rows + 1
    end
    return rows
  end)
end

local screen_rows_of = ScreenRows.new({
  win_call = vim.api.nvim_win_call,
  win_get_height = vim.api.nvim_win_get_height,
  win_text_height = vim.api.nvim_win_text_height,
  winsaveview = vim.fn.winsaveview,
})

local windows = function()
  return vim.api.nvim_tabpage_list_wins(0)
end

local is_covered = Covered.new({
  windows = windows,
  get_current_win = vim.api.nvim_get_current_win,
  win_get_config = vim.api.nvim_win_get_config,
  win_get_position = vim.api.nvim_win_get_position,
})
local covered = function(win)
  local buf = vim.api.nvim_win_get_buf(win)
  return is_covered(win, dials.height(file_of(buf), vim.bo[buf].filetype) + FACT_ROWS + TEETH_ROWS)
end

local short_windows = short_window.new()

local tab_stops_of = function(win)
  local buf = vim.api.nvim_win_get_buf(win)
  local info = vim.fn.getwininfo(win)[1]
  local own = vim.bo[buf].vartabstop
  local widths = own ~= "" and vim.tbl_map(tonumber, vim.split(own, ",")) or { vim.bo[buf].tabstop }
  return tab_stops.behind(widths, info.textoff, info.leftcol)
end

-- A fold further than this above the window changes the numbers only when the cursor moves, so
-- that a redraw stays fast in a block of many thousands of lines.
local LINES_COMPARED = 2000

local redraws = Redraws.new({
  schedule = vim.schedule,
  windows = windows,
  view_of = function(win, first_line)
    local top = vim.fn.line("w0", win)
    local cursor = vim.api.nvim_win_get_cursor(win)[1]
    local first = math.max(math.min(first_line or top, top), top - LINES_COMPARED)
    local rows = rows_between(win, first, math.min(cursor, vim.fn.line("w$", win)))
    local buf = vim.api.nvim_win_get_buf(win)
    local place = vim.api.nvim_win_get_config(win)
    return table.concat({
      rows,
      screen_rows_of(win)(cursor),
      tab_stops_of(win),
      vim.api.nvim_buf_get_changedtick(buf),
      tostring(place.hide),
      tostring(place.zindex),
      table.concat(vim.fn.win_screenpos(win), ","),
      vim.v.hlsearch,
      tostring(covered(win)),
    }, ":")
  end,
  changed = function(win)
    refresh(win)
  end,
})
local redraw_namespace = vim.api.nvim_create_namespace("pantry.sticky-context.redraws")

local clip_at = function(win, line, leftcol, bytes)
  if leftcol == 0 then
    return 0, 0
  end
  local column = vim.fn.virtcol2col(win, line, leftcol + 1)
  local cells = vim.fn.virtcol({ line, column }, true, win)
  if cells[2] <= leftcol then
    return bytes, 0
  end
  if cells[1] > leftcol then
    return column - 1, 0
  end
  local following = vim.fn.virtcol2col(win, line, cells[2] + 1)
  return following == column and bytes or following - 1, cells[2] - leftcol
end

local connections
local related = Idle.new({
  defer = defer,
  read = function(...)
    connections = connections
      or require("pantry.sticky-context.read.lsp_editor").new({
        blocks = blocks,
        defer = defer,
        run = run_process,
        project_root = function(file)
          return vim.fs.root(file, ".git")
        end,
      })
    return connections.read(...)
  end,
  changed = function(win)
    refresh(win)
  end,
})

local facts_of = function(win, buf, file, cursor, chain, steps, pinned, room)
  if #pinned == 0 then
    git.forget(win)
    if coverage then
      coverage.forget(win)
    end
    if test_reports then
      test_reports.forget(win)
    end
    related.forget(win)
    return nil
  end
  local row = facts.row(pinned)
  local subject = pinned[row]
  local history = history_of(win, buf, subject, cursor)
  local values, columns, node, root, kind_of, language = values_of(buf, subject, cursor, steps, history, file)
  if facts.is_current_function(chain, subject) then
    coverage = coverage
      or require("pantry.sticky-context.read.coverage_editor").new({
        editor = vim,
        refresh = refresh,
        refresh_visible = refresh_visible,
      })
    values.coverage = coverage.get(win, buf, file, subject, cursor, columns)
    values.breakpoints = breakpoints_of(buf, subject)
    values.search_matches = search_matches_of(win, subject)
  elseif coverage then
    coverage.forget(win)
  end
  local test = values.test_block
  local test_row
  if test then
    for index, scope in ipairs(pinned) do
      if scope.line == test.line then
        test_row = index
      end
    end
  end
  if test_row then
    local modified = vim.bo[buf].modified
    local revision = table.concat({ buf, vim.api.nvim_buf_get_changedtick(buf), modified and 1 or 0 }, ":")
    test_reports = test_reports or new_test_reports()
    local found = test_reports.get(win, test, revision, cursor[1] .. ":" .. cursor[2])
    if found then
      values.test_result = found.result
      values.test_code_time = found.code_time
      values.test_code_changed = modified
    end
  elseif test_reports then
    test_reports.forget(win)
  end
  if node and facts.is_current_function(chain, subject) then
    local tick = vim.api.nvim_buf_get_changedtick(buf)
    local line, col = node:start()
    local key = table.concat({ buf, tick, line, col }, ":")
    local answer = related.get(win, key, {
      buf = buf,
      tick = tick,
      node = node,
      root = root,
      kind_of = kind_of,
      language = language,
    }, cursor[1] .. ":" .. cursor[2], buf, tick)
    if answer then
      for name, value in pairs(answer) do
        if values[name] == nil then
          values[name] = value
        end
      end
    end
  else
    related.forget(win)
  end
  local chosen = facts.choose(values, config.limits, values.history and os.time(), { history = config.history })
  local options = { icons = config.icons, width_of = vim.fn.strdisplaywidth }
  local described = function(list)
    for _, fact in ipairs(list) do
      fact.parts = wording.parts(fact, options)
      fact.columns = fact_row.columns(fact.parts, options.width_of)
    end
    return list
  end
  local report
  for index, fact in ipairs(chosen) do
    if fact.name == "test_result" and test_row ~= row then
      local beside = described({ table.remove(chosen, index) })
      report = { row = test_row, beside = placing.place(beside, room(pinned[test_row]).beside) }
      break
    end
  end
  local split = fact_row.split(chosen)
  local space = room(pinned[row])
  local placed = { row = row, beside = placing.place(described(split.beside), space.beside) }
  local name = node and subject.kind == "function" and calls.declaration(node)
  local parts = space.free_rows > 0
    and fact_row.fit(name and vim.treesitter.get_node_text(name, buf), split.row, space.below, options)
  if parts then
    placed.line = { parts = parts, columns = fact_row.columns(parts, options.width_of) }
  end
  return placed, report
end

local draw_header = function(win, check_reports)
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  if not work_window.is(win) then
    redraws.forget(win)
    return draw.hide(win)
  end
  if covered(win) then
    redraws.remember(win)
    return draw.hide(win)
  end
  if check_reports then
    reports_after_rest()
  end
  local buf = vim.api.nvim_win_get_buf(win)
  local cursor = vim.api.nvim_win_get_cursor(win)
  local info = vim.fn.getwininfo(win)[1]
  local file = file_of(buf)
  local peeked = dials.is_peeked(file)
  local chain, steps = blocks.chain(buf, cursor, true)
  with_text(buf, chain)
  local pinnable = lines.worth_pinning(chain, cursor[1])
  local height = dials.height(file, vim.bo[buf].filetype)
  local row_of = screen_rows_of(win)
  for _, scope in ipairs(pinnable) do
    scope.row = row_of(scope.line)
  end
  -- The cursor of a window that is not current can be outside it.
  local room_above = math.min(row_of(cursor[1]), info.height - 1) - TEETH_ROWS
  local short = short_window.is(info.height)
  if short then
    room_above = short_windows.steady_room(win, cursor[1], room_above)
  end
  local choose = function(covered_rows)
    return pins.choose(peeked and pinnable or views.show(pinnable, dials.view(file)), {
      height = height,
      room = peeked and info.height - TEETH_ROWS or room_above,
      covered_rows = covered_rows,
    })
  end
  local text_columns = info.width - info.textoff
  local facts_for = function(pinned)
    return facts_of(win, buf, file, cursor, chain, steps, pinned, function(scope)
      return {
        beside = text_columns - math.max(0, vim.fn.strdisplaywidth(scope.text) - info.leftcol),
        below = text_columns,
        height = height,
        free_rows = short and 0 or room_above - #pinned,
      }
    end)
  end
  local chosen = choose(FACT_ROWS + TEETH_ROWS)
  local found, report = facts_for(chosen.pinned)
  if not (found and found.line) then
    local without_facts = choose(TEETH_ROWS)
    if #without_facts.pinned ~= #chosen.pinned then
      chosen = without_facts
      found, report = facts_for(chosen.pinned)
      -- A fact row here would cover the block that the first choice pinned.
      if found then
        found.line = nil
      end
    end
  end
  redraws.remember(win, chosen.pinned[1] and chosen.pinned[1].line)
  local lit = focus.lit(win)
  local lines = {}
  for index, scope in ipairs(chosen.pinned) do
    local cut, padding = clip_at(win, scope.line, info.leftcol, #scope.text)
    lines[index] = {
      line = scope.line,
      number = rows_between(win, scope.line, cursor[1]),
      text = scope.text,
      cut = cut,
      padding = padding,
      colours = colours.of_line(buf, scope.line),
    }
  end
  draw.show(
    win,
    header.rows(lines, {
      gutter = info.textoff,
      width = info.width,
      hidden = chosen.hidden,
      active = win == vim.api.nvim_get_current_win(),
      lit = lit and pins.opening(chosen.pinned, lit),
      facts = found,
      test_facts = report,
    }),
    tab_stops_of(win)
  )
end

refresh = function(win, check_reports)
  unlocked.run(win, draw_header, check_reports)
end

refresh_visible = function()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    refresh(win)
  end
  search_dirty = false
end

new_test_reports = function()
  return require("pantry.sticky-context.read.test_reports").new({
    idle = Idle.new,
    files = require("pantry.sticky-context.read.report_files").new({
      fs = vim.uv,
      schedule = vim.schedule,
      readers = {
        json = require("pantry.sticky-context.read.ctrf").new({ decode = vim.json.decode }),
        xml = require("pantry.sticky-context.read.junit").new({ char = vim.fn.nr2char }),
      },
    }),
    nextest = require("pantry.sticky-context.read.nextest").new({
      decode = vim.json.decode,
      relative = vim.fs.relpath,
      manifest = function(file)
        if vim.fn.executable("cargo") == 1 then
          return vim.fs.find("Cargo.toml", { path = vim.fs.dirname(file), upward = true })[1]
        end
      end,
      run = function(argv, done)
        local opts = { text = true, timeout = 1500, cwd = vim.fs.dirname(argv[#argv]) }
        return run_process(argv, opts, function(result)
          done(result.code == 0 and result.stdout or nil)
        end)
      end,
    }),
    project = function(file)
      local cwd = vim.fn.getcwd()
      return vim.fs.root(file, { { ".pwe", ".git" } }) or (vim.fs.relpath(cwd, file) and cwd) or vim.fs.dirname(file)
    end,
    relative = vim.fs.relpath,
    defer = defer,
    changed = function(win)
      if augroup then
        if win then
          refresh(win)
        else
          refresh_visible()
        end
      end
    end,
  })
end

local stop_report_check
reports_after_rest = function()
  if stop_report_check then
    stop_report_check()
  end
  local cancel
  cancel = Idle.after_rest(defer, function()
    if stop_report_check ~= cancel then
      return
    end
    stop_report_check = nil
    if test_reports then
      test_reports.check()
    end
    if coverage then
      coverage.check()
    end
  end)
  stop_report_check = cancel
end

local click = function(lhs)
  return function()
    local mouse = vim.fn.getmousepos()
    local line = draw.line_at(mouse.winid, mouse.winrow)
    if not line then
      return lhs
    end
    vim.schedule(function()
      unlocked.run("click", function()
        if vim.api.nvim_win_is_valid(mouse.winid) then
          vim.api.nvim_set_current_win(mouse.winid)
          require("pantry.cursor").jump_to_row(line)
        end
      end)
    end)
    return ""
  end
end

local turn = function(dial)
  return function()
    local buf = vim.api.nvim_get_current_buf()
    local changed = dials[dial](file_of(buf), vim.bo[buf].filetype)
    if config.remember and changed then
      local saved, err = memory.save(dials.set_heights())
      if not saved then
        vim.notify("sticky-context: could not save heights: " .. err, vim.log.levels.WARN)
      end
    end
    refresh(vim.api.nvim_get_current_win())
  end
end

local descriptions = {
  fewer = "Show fewer context lines",
  more = "Show more context lines",
  previous_view = "Show the previous view",
  next_view = "Show the next view",
  peek = "Show every level until the cursor moves",
  copy_path = "Copy the path to the cursor",
  click = "Go to the pinned line under the mouse",
}

M.is_enabled = function()
  return augroup ~= nil
end

M.enable = function()
  if augroup then
    return
  end
  dials = Dials.new(
    vim.tbl_extend("force", config.heights, { default = config.height }),
    config.remember and memory.load() or {}
  )
  local id = vim.api.nvim_create_augroup("pantry.sticky-context", {})
  augroup = id
  work_window.enter()
  draw.define_highlights()
  local recolour = function()
    draw.define_highlights()
    refresh_visible()
  end
  vim.api.nvim_create_autocmd("ColorScheme", { group = id, callback = recolour })
  vim.api.nvim_create_autocmd("OptionSet", { group = id, pattern = "background", callback = recolour })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufWinEnter", "BufFilePost" }, {
    group = id,
    callback = function(event)
      if event.event == "CursorMoved" or event.event == "CursorMovedI" then
        dials.end_peek(file_of(event.buf))
        observe_search_pattern()
        if search_dirty then
          return refresh_visible()
        end
      end
      refresh(vim.api.nvim_get_current_win(), true)
    end,
  })
  local buffer_changes =
    { "DiagnosticChanged", "FileType", "TextChanged", "TextChangedI", "TextChangedP", "BufWritePost" }
  vim.api.nvim_create_autocmd(buffer_changes, {
    group = id,
    callback = function(event)
      -- Refreshing one window can close a header float that is later in the list.
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == event.buf then
          refresh(win)
        end
      end
    end,
  })
  vim.api.nvim_create_autocmd({
    "BufFilePost",
    "BufWritePost",
    "BufUnload",
    "FileChangedShellPost",
    "LspAttach",
    "LspDetach",
    "TextChanged",
    "TextChangedI",
    "TextChangedP",
  }, {
    group = id,
    callback = function(event)
      local lifecycle = event.event == "LspAttach" or event.event == "LspDetach" or event.event == "BufUnload"
      if
        lifecycle and connections and connections.temporary(event.buf)
        or vim.bo[event.buf].buftype ~= ""
        or vim.api.nvim_buf_get_name(event.buf) == ""
      then
        return
      end
      related.clear()
      vim.schedule(function()
        if augroup == id then
          refresh_visible()
        end
      end)
    end,
  })
  vim.api.nvim_create_autocmd("WinScrolled", {
    group = id,
    callback = function()
      local changes = vim.v.event
      if next(changes) == nil then
        refresh(vim.api.nvim_get_current_win(), true)
        return
      end
      for key in pairs(changes) do
        local win = tonumber(key)
        if win then
          refresh(win, true)
        end
      end
    end,
  })
  vim.api.nvim_create_autocmd("WinEnter", {
    group = id,
    callback = function()
      work_window.enter()
      refresh_visible()
    end,
  })
  vim.api.nvim_create_autocmd({ "FocusGained", "ShellCmdPost", "TermClose" }, {
    group = id,
    callback = function()
      git.clear()
      related.clear()
      refresh_visible()
    end,
  })
  vim.api.nvim_create_autocmd("TabLeave", {
    group = id,
    callback = function()
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        git.forget(win)
        if coverage then
          coverage.forget(win)
        end
        related.forget(win)
      end
    end,
  })
  vim.api.nvim_create_autocmd("User", {
    group = id,
    pattern = "PantryFocus",
    callback = refresh_visible,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = id,
    callback = function(event)
      local win = tonumber(event.match)
      git.forget(win)
      if coverage then
        coverage.forget(win)
      end
      if test_reports then
        test_reports.forget(win)
      end
      related.forget(win)
      redraws.forget(win)
      short_windows.forget(win)
      draw.hide(win)
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", { group = id, callback = M.disable })
  vim.api.nvim_set_decoration_provider(redraw_namespace, { on_start = redraws.on_redraw })
  local mapped = {}
  for _, mapping in ipairs(vim.api.nvim_get_keymap("n")) do
    mapped[mapping.lhsraw] = true
    if mapping.lhsrawalt then
      mapped[mapping.lhsrawalt] = true
    end
  end
  for dial, lhs in pairs(config.keys) do
    if lhs and not mapped[vim.keycode(lhs)] then
      local action = dial == "copy_path" and copy_path or dial == "click" and click(lhs) or turn(dial)
      keymaps.map("n", lhs, action, { desc = "sticky-context: " .. descriptions[dial], expr = dial == "click" })
    end
  end
  refresh_visible()
end

M.disable = function()
  if not augroup then
    return
  end
  keymaps.unmap()
  vim.api.nvim_del_augroup_by_id(augroup)
  augroup = nil
  last_pattern, last_case, last_magic, last_overlaps = nil, nil, nil, nil
  search_dirty = false
  if stop_report_check then
    stop_report_check()
    stop_report_check = nil
  end
  git.clear()
  if test_reports then
    test_reports.clear()
  end
  related.clear()
  vim.api.nvim_set_decoration_provider(redraw_namespace, {})
  redraws.clear()
  unlocked.clear()
  draw.hide_all()
  draw.clear_highlights()
  dials = nil
  if coverage then
    coverage.close()
    coverage = nil
  end
end

local rows = function(value)
  return type(value) == "number" and value >= 0 and value % 1 == 0
end

local validate = function(opts)
  vim.validate("pantry.sticky-context", opts, "table", true)
  opts = opts or {}
  vim.validate("pantry.sticky-context.height", opts.height, rows, true, "a whole number, 0 or more")
  vim.validate("pantry.sticky-context.heights", opts.heights, "table", true)
  for filetype, height in pairs(opts.heights or {}) do
    vim.validate("pantry.sticky-context.heights." .. filetype, height, rows, false, "a whole number, 0 or more")
  end
  vim.validate("pantry.sticky-context.keys", opts.keys, "table", true)
  for dial, lhs in pairs(opts.keys or {}) do
    local option = "pantry.sticky-context.keys." .. tostring(dial)
    vim.validate(option, descriptions[dial], "string", false, "the name of a dial")
    vim.validate(option, lhs, function(value)
      return value == false or type(value) == "string" and value ~= ""
    end, "a nonempty mapping or false")
  end
  vim.validate("pantry.sticky-context.limits", opts.limits, "table", true)
  for name, limit in pairs(opts.limits or {}) do
    local option = "pantry.sticky-context.limits." .. tostring(name)
    vim.validate(option, name, function(key)
      return defaults.limits[key] ~= nil
    end, "the name of a limit")
    if name == "coverage" then
      vim.validate(option, limit, function(value)
        return rows(value) and value <= 100
      end, "a whole percentage from 0 to 100")
    else
      vim.validate(option, limit, rows, "a whole number, 0 or more")
    end
  end
  vim.validate("pantry.sticky-context.remember", opts.remember, "boolean", true)
  vim.validate("pantry.sticky-context.history", opts.history, "boolean", true)
  vim.validate("pantry.sticky-context.icons", opts.icons, "boolean", true)
  vim.validate("pantry.sticky-context.enabled", opts.enabled, "boolean", true)
end

M.setup = function(opts)
  validate(opts)
  M.disable()
  config = vim.tbl_deep_extend("force", defaults, opts or {})
  if config.enabled ~= false then
    M.enable()
  end
end

return M
