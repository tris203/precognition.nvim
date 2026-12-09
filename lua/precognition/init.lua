local compat = require("precognition.compat")
local defaults = require("precognition.defaults")
local HintPlan = require("precognition.hint_plan")
local ObservedCommandAdapter = require("precognition.observed_command_adapter")
local Renderer = require("precognition.renderer")
local VirtLine = require("precognition.virt_line")

local M = {}

---@class Precognition.HintOpts
---@field text string
---@field prio number

---@class Precognition.TargetedMotionHintConfig
---@field enabled boolean
---@field prio number

---@alias Precognition.PlaceLoc integer

---@class (exact) Precognition.HintConfig
---@field w Precognition.HintOpts
---@field e Precognition.HintOpts
---@field b Precognition.HintOpts
---@field W Precognition.HintOpts
---@field E Precognition.HintOpts
---@field B Precognition.HintOpts
---@field Zero Precognition.HintOpts
---@field MatchingPair Precognition.HintOpts
---@field Caret Precognition.HintOpts
---@field Dollar Precognition.HintOpts

---@class Precognition.GutterHintConfig
---@field G Precognition.HintOpts
---@field gg Precognition.HintOpts
---@field PrevParagraph Precognition.HintOpts
---@field NextParagraph Precognition.HintOpts

---@class Precognition.Config
---@field debounceMs integer
---@field startVisible boolean
---@field showBlankVirtLine boolean
---@field highlightFullVirtLine boolean
---@field highlightColor vim.api.keyset.highlight
---@field targetedMotionHighlightColor vim.api.keyset.highlight
---@field textObjectHighlightColors vim.api.keyset.highlight[]
---@field targetedMotionHints Precognition.TargetedMotionHintConfig
---@field hints Precognition.HintConfig
---@field gutterHints Precognition.GutterHintConfig
---@field disabled_fts string[]

---@class Precognition.PartialConfig
---@field debounceMs? integer
---@field startVisible? boolean
---@field showBlankVirtLine? boolean
---@field highlightFullVirtLine? boolean
---@field highlightColor? vim.api.keyset.highlight
---@field targetedMotionHighlightColor? vim.api.keyset.highlight
---@field textObjectHighlightColors? vim.api.keyset.highlight[]
---@field targetedMotionHints? Precognition.TargetedMotionHintConfig
---@field hints? Precognition.HintConfig
---@field gutterHints? Precognition.GutterHintConfig

---@class (exact) Precognition.VirtLine
---@field w? Precognition.PlaceLoc
---@field e? Precognition.PlaceLoc
---@field b? Precognition.PlaceLoc
---@field W? Precognition.PlaceLoc
---@field E? Precognition.PlaceLoc
---@field B? Precognition.PlaceLoc
---@field Zero Precognition.PlaceLoc
---@field Caret Precognition.PlaceLoc
---@field Dollar Precognition.PlaceLoc
---@field MatchingPair Precognition.PlaceLoc

---@class Precognition.InlineHintCandidate
---@field label string
---@field col integer
---@field prio number
---@field hl_group? string

---@class Precognition.TargetedMotionHint
---@field label string
---@field col integer
---@field prio? number

---@class Precognition.TextObjectAnchor
---@field label string
---@field col integer
---@field prio integer

---@class Precognition.RangePreview
---@field start_col integer
---@field end_col integer
---@field depth integer

---@class (exact) Precognition.GutterHints
---@field G Precognition.PlaceLoc
---@field gg Precognition.PlaceLoc
---@field PrevParagraph Precognition.PlaceLoc
---@field NextParagraph Precognition.PlaceLoc

---@class Precognition.ExtraPadding
---@field start integer
---@field length integer

---@type Precognition.Config
local default = defaults.config

---@type Precognition.Config
local config = vim.deepcopy(default)

---@type boolean
local dirty -- whether a redraw is needed
---@type boolean
local visible = false

---@type integer
local au = vim.api.nvim_create_augroup("precognition", { clear = true })
---@type Precognition.Renderer
local renderer = Renderer.new()
---@type Precognition.ObservedCommandAdapter
local observed_command
---@type boolean
local handling_key = false
---@type boolean
local restoring_visual_selection = false
---@type boolean
local was_count_suppressed = false

---@type function?
local cached_on_cursor_moved
local get_observed_command

local function clear_hints(bufnr)
    renderer:clear(bufnr)
    dirty = true
end

---@param marks Precognition.VirtLine | Precognition.InlineHintCandidate[] | nil
---@param line_len integer
---@param extra_padding Precognition.ExtraPadding[]
---@param min_width? integer
---@param leading_pad? integer
---@return table
local function build_virt_line(marks, line_len, extra_padding, min_width, leading_pad)
    return VirtLine.build(config, marks, line_len, extra_padding, min_width, leading_pad)
end

---@param gutter_hints Precognition.PlannedGutterHint[]
---@param bufnr? integer -- buffer number
---@return nil
local function apply_gutter_hints(gutter_hints, bufnr)
    bufnr = bufnr or vim.api.nvim_get_current_buf()
    for hint, _ in pairs(config.gutterHints) do
        renderer:clear_gutter_hint(hint)
    end

    for _, gutter_hint in ipairs(gutter_hints) do
        renderer:render_gutter_hint(gutter_hint.hint, gutter_hint.loc, bufnr, gutter_hint.text)
    end
end

---@param cur_line string
---@param charcol number
---@param offset number
---@return number
---@return string
---@return number
local function calculate_visual_cursorcol(cur_line, charcol, offset)
    return VirtLine.calculate_visual_cursorcol(cur_line, charcol, offset)
end

--- Find the display-column slice of the virtual line that lines up with the
--- cursor's wrapped screen row.
---
--- With 'linebreak'/'breakindent' (or any wrapping that doesn't break at exact
--- multiples of the window width) a wrapped row does not start at a multiple of
--- the width, so the slice can't be derived from `cursorcol` alone. Instead ask
--- Neovim which screen row each buffer column lands on and take the contiguous
--- run sharing the cursor's row.
---@param lnum integer
---@param leading_pad integer width of the inline indent preceding the line
---@return integer|nil start_col 0-based display column to slice from
---@return integer|nil width number of display columns in the row
local function wrapped_row_slice(lnum, leading_pad)
    local winid = vim.api.nvim_get_current_win()
    local cursor_bytecol = vim.fn.col(".")
    local sp = vim.fn.screenpos(winid, lnum, cursor_bytecol)
    if not sp or sp.row == 0 then
        return nil, nil
    end
    local target_row = sp.row
    local line = vim.api.nvim_get_current_line()

    local function row_of(col)
        local p = vim.fn.screenpos(winid, lnum, col)
        return p and p.row or 0
    end

    -- first buffer column on the row
    local lo, hi = 1, cursor_bytecol
    while lo < hi do
        local mid = math.floor((lo + hi) / 2)
        if row_of(mid) == target_row then
            hi = mid
        else
            lo = mid + 1
        end
    end
    local first = lo

    -- last buffer column on the row
    lo, hi = cursor_bytecol, #line
    while lo < hi do
        local mid = math.floor((lo + hi + 1) / 2)
        if row_of(mid) == target_row then
            lo = mid
        else
            hi = mid - 1
        end
    end
    local last = lo

    -- A single-row line (including one that doesn't wrap at all) is left to the
    -- width-multiple path so that any full-width padding is preserved.
    if first == 1 and last == #line then
        return nil, nil
    end

    local start_col = leading_pad + vim.fn.strwidth(line:sub(1, first - 1))
    local end_col = leading_pad + vim.fn.strwidth(line:sub(1, last))
    if first == 1 then
        start_col = 0
    end
    return start_col, end_col - start_col
end

local function display_marks_impl()
    local utils = require("precognition.utils")
    local bufnr = vim.api.nvim_get_current_buf()
    local cursorline = vim.fn.line(".")
    if cursorline < 1 or cursorline > vim.api.nvim_buf_line_count(bufnr) then
        return
    end
    local buf_line = utils.sanitise_nul(vim.api.nvim_get_current_line())
    local cursorcol, cur_line, tab_width =
        calculate_visual_cursorcol(buf_line, vim.fn.charcol("."), vim.fn.indent(cursorline))
    if renderer:extmark() and not dirty then
        return
    end

    local line_len = vim.fn.strcharlen(cur_line)

    local leading_pad = utils.get_inline_virtual_indent(vim.api.nvim_get_current_win(), cursorline)

    ---@type Precognition.ExtraPadding[]
    local extra_padding = {}

    local function add_inlay_hint_padding()
        if compat.inlay_hints_enabled({ bufnr = 0 }) then
            local inlays_hints = compat.get_inlay_hints({
                bufnr = 0,
                range = {
                    start = { line = cursorline - 1, character = 0 },
                    ["end"] = { line = cursorline - 1, character = line_len - 1 },
                },
            })

            for _, hint in ipairs(inlays_hints) do
                local length, ws_offset = utils.calc_ws_offset(hint, tab_width, buf_line)
                table.insert(extra_padding, { start = ws_offset, length = length })
            end
        end
    end

    local motions = require("precognition.motions").get_motions()
    local command_state = get_observed_command():snapshot()
    local plan = HintPlan.build({
        bufnr = bufnr,
        mode = vim.api.nvim_get_mode().mode,
        disabled_fts = config.disabled_fts,
        command_state = command_state,
        current_line = cur_line,
        cursorcol = cursorcol,
        line_len = line_len,
        motions = motions,
        config = config,
        charsearch = vim.fn.getcharsearch(),
        recording = vim.fn.reg_recording() ~= "",
    })
    local count_suppressed = command_state.count_suppressed
    if plan.message and (not count_suppressed or not was_count_suppressed) then
        vim.notify_once(plan.message, vim.log.levels.INFO)
    end
    was_count_suppressed = count_suppressed

    if plan.skip_render then
        clear_hints(bufnr)
        return
    end

    if plan.kind == "text_object" then
        apply_gutter_hints({})
        add_inlay_hint_padding()
        utils.add_multibyte_padding(cur_line, extra_padding, line_len)

        local min_width
        if config.highlightFullVirtLine then
            local win_info = vim.fn.getwininfo(vim.fn.win_getid())
            local textoff = win_info and win_info[1] and win_info[1].textoff or 0
            min_width = vim.api.nvim_win_get_width(0) - textoff
        end

        local virt_line = VirtLine.build_text_object(
            config,
            plan.text_object_anchors or {},
            line_len,
            extra_padding,
            min_width,
            plan.text_object_ranges,
            leading_pad
        )

        if config.showBlankVirtLine or (virt_line and #virt_line > 0) then
            renderer:render_inline_hint_virt_line(bufnr, cursorline, virt_line)
        end

        dirty = false
        return
    end

    -- FIXME: Lua patterns don't play nice with utf-8, we need a better way to
    -- get char offsets for more complex motions.

    add_inlay_hint_padding()
    --multicharacter padding

    utils.add_multibyte_padding(cur_line, extra_padding, line_len)

    local min_width
    if config.highlightFullVirtLine then
        local win_info = vim.fn.getwininfo(vim.fn.win_getid())
        local textoff = win_info and win_info[1] and win_info[1].textoff or 0
        min_width = vim.api.nvim_win_get_width(0) - textoff
    end
    ---@type Precognition.InlineHintCandidate[]
    local inline_hints = assert(plan.inline_hints)
    local virt_line = build_virt_line(inline_hints, line_len, extra_padding, min_width, leading_pad)

    -- TODO: can we add indent lines to the virt line to match indent-blankline or similar (if installed)?

    if vim.wo.wrap then
        local win_info = vim.fn.getwininfo(vim.fn.win_getid())
        local textoff = win_info and win_info[1] and win_info[1].textoff or 0
        local win_width = vim.api.nvim_win_get_width(0) - textoff
        local start_col, row_width = wrapped_row_slice(cursorline, leading_pad)
        if start_col then
            virt_line = VirtLine.fit_to_wrap(virt_line, cursorcol + leading_pad, row_width, start_col)
        else
            virt_line = VirtLine.fit_to_wrap(virt_line, cursorcol + leading_pad, win_width)
        end
    end

    -- create (or overwrite) the extmark
    if config.showBlankVirtLine or (virt_line and #virt_line > 0) then
        renderer:render_inline_hint_virt_line(bufnr, cursorline, virt_line)
    end
    apply_gutter_hints(plan.planned_gutter_hints or {})

    dirty = false
end

local function display_marks()
    local was_handling_key = handling_key
    handling_key = true
    local ok, err = xpcall(display_marks_impl, debug.traceback)
    handling_key = was_handling_key
    if not ok then
        error(err)
    end
end

local function restore_visual_selection(win, bufnr, cursor, visual_start)
    if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= bufnr then
        return
    end
    if
        vim.api.nvim_get_current_win() ~= win or not ObservedCommandAdapter.is_visual_mode(vim.api.nvim_get_mode().mode)
    then
        return
    end

    local was_handling_key = handling_key
    handling_key = true
    restoring_visual_selection = true
    local ok, err = pcall(function()
        vim.cmd("normal! o")
        vim.api.nvim_win_set_cursor(0, { visual_start[2], visual_start[3] - 1 })
        vim.cmd("normal! o")
        vim.api.nvim_win_set_cursor(0, cursor)
    end)
    restoring_visual_selection = false
    handling_key = was_handling_key
    if not ok then
        error(err)
    end
end

---@param preserve_visual boolean?
---@param fn fun()
local function preserving_visual_selection(preserve_visual, fn)
    if not preserve_visual or not ObservedCommandAdapter.is_visual_mode(vim.api.nvim_get_mode().mode) then
        fn()
        return
    end

    local win = vim.api.nvim_get_current_win()
    local bufnr = vim.api.nvim_get_current_buf()
    local cursor = vim.api.nvim_win_get_cursor(win)
    local visual_start = vim.fn.getpos("v")
    fn()
    restore_visual_selection(win, bufnr, cursor, visual_start)
end

---@param preserve_visual boolean?
local function redraw_marks(preserve_visual)
    preserving_visual_selection(preserve_visual, display_marks)

    renderer:flush(vim.api.nvim_get_current_buf())
end

function get_observed_command()
    if not observed_command then
        observed_command = ObservedCommandAdapter.new({
            is_visible = function()
                return visible
            end,
            mark_dirty = function()
                dirty = true
            end,
            redraw = redraw_marks,
            current_mode = function()
                return vim.api.nvim_get_mode().mode
            end,
        })
    end

    return observed_command
end

local function on_insert_enter(ev)
    clear_hints(ev.buf)
end

---@param draw fun()
local function cursor_moved_handler(draw)
    return function(ev)
        if restoring_visual_selection then
            return
        end

        local mode = vim.api.nvim_get_mode().mode
        local command = get_observed_command()
        local text_object_selection_finished = ObservedCommandAdapter.is_visual_mode(mode)
            and command:snapshot().text_object_hints_visible
        if not ObservedCommandAdapter.is_visual_mode(mode) or text_object_selection_finished then
            command:reset()
        end
        local buf = ev and ev.buf or vim.api.nvim_get_current_buf()
        renderer:clear_inline_hint_if_moved(buf, vim.api.nvim_win_get_cursor(0)[1])
        dirty = true
        if ObservedCommandAdapter.is_visual_mode(mode) and not text_object_selection_finished then
            preserving_visual_selection(true, draw)
        else
            draw()
        end
    end
end

local function on_buf_leave(ev)
    clear_hints(ev.buf)
end

local function create_command()
    local subcommands = {
        peek = M.peek,
        toggle = M.toggle,
        show = M.show,
        hide = M.hide,
    }

    local function execute(args)
        local cmd_args = args.fargs
        local subcmd = cmd_args[1]
        if not subcmd then
            return
        end
        if subcommands[subcmd] then
            subcommands[subcmd]()
        else
            vim.notify("Invalid subcommand: " .. subcmd, vim.log.levels.ERROR, {
                title = "Precognition",
            })
        end
    end

    local function complete(_line, _len, _arg_lead)
        return vim.tbl_keys(subcommands)
    end

    vim.api.nvim_create_user_command("Precognition", execute, {
        nargs = "*",
        complete = complete,
    })
end

local function make_draw()
    local prev_line
    local draw = display_marks
    if config.debounceMs > 0 then
        local debounced = require("precognition.utils").debounce_trailing(function()
            if not visible then
                return
            end
            display_marks()
        end, config.debounceMs)
        draw = function(...)
            local line = vim.api.nvim_win_get_cursor(0)[1]
            if line == prev_line then
                display_marks()
            else
                prev_line = line
            end
            debounced(...)
        end
    end

    return draw
end

local function get_on_cursor_moved()
    if not cached_on_cursor_moved then
        cached_on_cursor_moved = cursor_moved_handler(make_draw())
    end

    return cached_on_cursor_moved
end

---@param key string
local function on_key(key)
    if handling_key then
        return
    end

    local mode = vim.api.nvim_get_mode().mode
    if not ObservedCommandAdapter.is_supported_mode(mode) then
        return
    end

    handling_key = true
    local ok, err = xpcall(function()
        get_observed_command():observe_key(key, mode)
    end, debug.traceback)

    handling_key = false
    if not ok then
        error(err)
    end
end

--- Show the hints until the next keypress or CursorMoved event
function M.peek()
    display_marks()

    vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "BufLeave" }, {
        buffer = vim.api.nvim_get_current_buf(),
        once = true,
        group = au,
        callback = on_buf_leave,
    })
end

--- Enable automatic showing of hints
function M.show()
    if visible then
        return
    end
    visible = true
    cached_on_cursor_moved = nil

    vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave" }, {
        group = au,
        callback = function(ev)
            local function refresh()
                if visible then
                    dirty = true
                    display_marks()
                end
            end
            -- RecordingLeave fires before reg_recording() is cleared.
            if ev.event == "RecordingLeave" then
                vim.schedule(refresh)
            else
                refresh()
            end
        end,
    })

    -- clear and redraw the hints when the cursor moves
    vim.api.nvim_create_autocmd("CursorMoved", {
        group = au,
        callback = get_on_cursor_moved(),
    })

    -- clear the extmark entirely when leaving a buffer (hints should only show in current buffer)
    vim.api.nvim_create_autocmd("BufLeave", {
        group = au,
        callback = on_buf_leave,
    })

    -- clear extmarks and gutter hints when the cursor moves in insert mode
    vim.api.nvim_create_autocmd("CursorMovedI", {
        group = au,
        callback = on_insert_enter,
    })
    vim.api.nvim_create_autocmd("InsertEnter", {
        group = au,
        callback = on_insert_enter,
    })

    display_marks()
end

--- Disable automatic showing of hints
function M.hide()
    visible = false
    get_observed_command():reset()
    cached_on_cursor_moved = nil
    was_count_suppressed = false
    clear_hints()
    au = vim.api.nvim_create_augroup("precognition", { clear = true })
end

--- Toggle automatic showing of hints
--- with return value indicating the visible state
function M.toggle()
    if visible then
        M.hide()
    else
        M.show()
    end
    return visible
end

--- Return whether automatic hints are currently visible.
---@return boolean
function M.is_visible()
    return visible
end

local function setup_highlights()
    vim.api.nvim_set_hl(0, "PrecognitionHighlight", config.highlightColor)
    vim.api.nvim_set_hl(0, "PrecognitionTargetedMotion", config.targetedMotionHighlightColor)
    vim.api.nvim_set_hl(0, "PrecognitionTextObjectHint", { link = "PrecognitionHighlight" })
    vim.api.nvim_set_hl(0, "PrecognitionTextObjectAvailability", { link = "PrecognitionHighlight" })
    for index, highlight in ipairs(config.textObjectHighlightColors) do
        vim.api.nvim_set_hl(0, "PrecognitionTextObjectRange" .. index, highlight)
    end
end

---@param opts Precognition.PartialConfig
function M.setup(opts)
    opts = opts or {}
    if opts.startVisible == false then
        M.hide()
    end

    config = vim.tbl_deep_extend("force", vim.deepcopy(default), opts)
    if opts.highlightColor then
        config.highlightColor = opts.highlightColor
    end
    if opts.targetedMotionHighlightColor then
        config.targetedMotionHighlightColor = opts.targetedMotionHighlightColor
    end
    if opts.textObjectHighlightColors then
        config.textObjectHighlightColors = opts.textObjectHighlightColors
    end

    renderer:reset()
    au = vim.api.nvim_create_augroup("precognition", { clear = true })
    cached_on_cursor_moved = nil
    get_observed_command():reset()
    handling_key = false
    restoring_visual_selection = false
    was_count_suppressed = false

    setup_highlights()
    vim.api.nvim_create_autocmd("ColorScheme", {
        desc = "Set precognition.nvim's highlights up",
        group = au,
        callback = setup_highlights,
    })

    create_command()

    vim.on_key(on_key, renderer:ns())
    if config.startVisible then
        M.show()
    end
end

return M
