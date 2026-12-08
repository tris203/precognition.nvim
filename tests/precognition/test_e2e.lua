local eq = MiniTest.expect.equality
local ss = MiniTest.expect.reference_screenshot
local child = MiniTest.new_child_neovim()

describe("e2e tests", function()
    before_each(function()
        child.restart({ "-u", "scripts/minimal_init.lua" })
    end)
    after_each(function()
        if child.is_running() then
            child.stop()
        end
    end)

    it("auto commands are set", function()
        child.lua_func(function()
            local eq = MiniTest.expect.equality
            local precognition = require("precognition")

            precognition.setup({ targetedMotionHints = { enabled = false } })
            local autocmds = vim.api.nvim_get_autocmds({ group = "precognition" })
            eq(7, vim.tbl_count(autocmds))
            precognition.peek()
            autocmds = vim.api.nvim_get_autocmds({ group = "precognition" })
            eq(10, vim.tbl_count(autocmds))
        end)
    end)

    it("virtual line is displayed and updated", function()
        child.lua_func(function()
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.api.nvim_buf_set_lines(
                0,
                0,
                -1,
                false,
                { "Hello World this is a test", "line 2", "", "line 4", "", "line 6" }
            )
            vim.api.nvim_win_set_cursor(0, { 1, 1 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("screenshots targeted motion discovery hints", function()
        child.lua_func(function()
            require("precognition").setup()
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "ab cab!a" })
            vim.api.nvim_win_set_cursor(0, { 1, 3 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("screenshots repeat targeted motion hints", function()
        child.lua_func(function()
            require("precognition").setup()
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "abacadaba" })
            vim.api.nvim_win_set_cursor(0, { 1, 4 })
            vim.fn.setcharsearch({ char = "a", forward = 1, ["until"] = 0 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("hides all hints in insert mode", function()
        child.lua_func(function()
            local precognition = require("precognition")
            local eq = MiniTest.expect.equality
            local neq = MiniTest.expect.no_equality
            local function get_gutter_extmarks(buffer)
                local gutter_extmarks = {}
                for _, extmark in
                    pairs(vim.api.nvim_buf_get_extmarks(buffer, -1, 0, -1, {
                        details = true,
                    }))
                do
                    if extmark[4] and extmark[4].sign_name and extmark[4].sign_name:match("precognition_gutter") then
                        table.insert(gutter_extmarks, extmark)
                    end
                end
                return gutter_extmarks
            end
            local buffer = vim.api.nvim_create_buf(true, false)
            vim.api.nvim_set_current_buf(buffer)
            vim.api.nvim_buf_set_lines(
                buffer,
                0,
                -1,
                false,
                { "Hello World this is a test", "line 2", "", "line 4", "", "line 6" }
            )
            vim.api.nvim_win_set_cursor(0, { 1, 1 })

            precognition.setup({ targetedMotionHints = { enabled = false } })
            precognition.hide()
            precognition.show()

            neq(
                nil,
                (
                    vim.api.nvim_buf_get_extmarks(buffer, vim.api.nvim_create_namespace("precognition"), 0, -1, {})[1]
                    or {}
                )[1]
            )
            neq({}, get_gutter_extmarks(buffer))

            vim.api.nvim_exec_autocmds("InsertEnter", { group = "precognition" })

            eq(
                nil,
                (
                    vim.api.nvim_buf_get_extmarks(buffer, vim.api.nvim_create_namespace("precognition"), 0, -1, {})[1]
                    or {}
                )[1]
            )
            eq({}, get_gutter_extmarks(buffer))
        end)
    end)

    it("does not redraw pending debounced hints in insert mode", function()
        child.lua_func(function()
            local precognition = require("precognition")
            local eq = MiniTest.expect.equality
            local neq = MiniTest.expect.no_equality
            local function get_gutter_extmarks(buffer)
                local gutter_extmarks = {}
                for _, extmark in
                    pairs(vim.api.nvim_buf_get_extmarks(buffer, -1, 0, -1, {
                        details = true,
                    }))
                do
                    if extmark[4] and extmark[4].sign_name and extmark[4].sign_name:match("precognition_gutter") then
                        table.insert(gutter_extmarks, extmark)
                    end
                end
                return gutter_extmarks
            end
            precognition.setup({
                debounceMs = 100,
            })

            local buffer = vim.api.nvim_create_buf(true, false)
            vim.api.nvim_set_current_buf(buffer)
            vim.api.nvim_buf_set_lines(
                buffer,
                0,
                -1,
                false,
                { "Hello World this is a test", "line 2", "", "line 4", "", "line 6" }
            )
            vim.api.nvim_win_set_cursor(0, { 1, 1 })

            precognition.hide()
            precognition.show()

            neq(
                nil,
                (
                    vim.api.nvim_buf_get_extmarks(buffer, vim.api.nvim_create_namespace("precognition"), 0, -1, {})[1]
                    or {}
                )[1]
            )

            vim.api.nvim_win_set_cursor(0, { 2, 1 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

            local get_mode = vim.api.nvim_get_mode
            rawset(vim.api, "nvim_get_mode", function()
                return { mode = "i" }
            end)

            local ok, err = pcall(function()
                vim.api.nvim_exec_autocmds("InsertEnter", { group = "precognition" })

                vim.wait(200)
            end)
            rawset(vim.api, "nvim_get_mode", get_mode)
            if not ok then
                error(err)
            end

            eq(
                nil,
                (
                    vim.api.nvim_buf_get_extmarks(buffer, vim.api.nvim_create_namespace("precognition"), 0, -1, {})[1]
                    or {}
                )[1]
            )
            eq({}, get_gutter_extmarks(buffer))
        end)
    end)

    it("shows hints immediately when debounce is configured", function()
        child.lua_func(function()
            local precognition = require("precognition")
            local neq = MiniTest.expect.no_equality
            local function get_gutter_extmarks(buffer)
                local gutter_extmarks = {}
                for _, extmark in
                    pairs(vim.api.nvim_buf_get_extmarks(buffer, -1, 0, -1, {
                        details = true,
                    }))
                do
                    if extmark[4] and extmark[4].sign_name and extmark[4].sign_name:match("precognition_gutter") then
                        table.insert(gutter_extmarks, extmark)
                    end
                end
                return gutter_extmarks
            end
            precognition.setup({
                debounceMs = 200,
                targetedMotionHints = { enabled = false },
            })

            local buffer = vim.api.nvim_create_buf(true, false)
            vim.api.nvim_set_current_buf(buffer)
            vim.api.nvim_buf_set_lines(
                buffer,
                0,
                -1,
                false,
                { "Hello World this is a test", "line 2", "", "line 4", "", "line 6" }
            )
            vim.api.nvim_win_set_cursor(0, { 1, 1 })

            precognition.hide()
            precognition.show()

            neq(
                nil,
                (
                    vim.api.nvim_buf_get_extmarks(buffer, vim.api.nvim_create_namespace("precognition"), 0, -1, {})[1]
                    or {}
                )[1]
            )
            neq({}, get_gutter_extmarks(buffer))
        end)
    end)

    it("supports debounce", function()
        child.lua_func(function()
            local precognition = require("precognition")
            local eq = MiniTest.expect.equality
            local neq = MiniTest.expect.no_equality
            precognition.setup({
                debounceMs = 200,
                targetedMotionHints = { enabled = false },
            })

            local buffer = vim.api.nvim_create_buf(true, false)
            vim.api.nvim_set_current_buf(buffer)
            vim.api.nvim_buf_set_lines(
                buffer,
                0,
                -1,
                false,
                { "Hello World this is a test", "line 2", "", "line 4", "", "line 6" }
            )

            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

            local ns = vim.api.nvim_create_namespace("precognition")

            eq(nil, (vim.api.nvim_buf_get_extmarks(buffer, ns, 0, -1, {})[1] or {})[1])

            eq(
                {},
                vim.api.nvim_buf_get_extmarks(buffer, ns, 0, -1, {
                    details = true,
                })
            )

            local ok = vim.wait(500, function()
                return (vim.api.nvim_buf_get_extmarks(buffer, ns, 0, -1, {})[1] or {})[1] ~= nil
            end)

            neq(false, ok)
            local extmark_id = vim.api.nvim_buf_get_extmarks(buffer, ns, 0, -1, {})[1][1]
            neq(nil, extmark_id)

            local extmarks = vim.api.nvim_buf_get_extmark_by_id(buffer, ns, extmark_id, {
                details = true,
            })

            eq(vim.api.nvim_win_get_cursor(0)[1] - 1, extmarks[1])
            eq("^   e w                  $", extmarks[3].virt_lines[1][1][1])
        end)
    end)

    it("pads virtual lines to clear leading inline virtual text", function()
        child.lua_func(function()
            local eq = MiniTest.expect.equality
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha beta gamma", "one two three" })
            local ns = vim.api.nvim_create_namespace("org_indent")
            vim.api.nvim_buf_set_extmark(0, ns, 0, 0, {
                virt_text = { { "   ", "Comment" } },
                virt_text_pos = "inline",
            })
            vim.api.nvim_win_set_cursor(0, { 1, 0 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

            local virt_line
            for _, mark in
                ipairs(vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("precognition"), 0, -1, {
                    details = true,
                }))
            do
                if mark[4].virt_lines then
                    virt_line = mark[4].virt_lines[1]
                end
            end
            local text = ""
            for _, chunk in ipairs(virt_line) do
                text = text .. chunk[1]
            end
            eq("   ^   e w        $", text)
        end)
    end)

    it("keeps the leading inline virtual text padding during a virtualedit block selection", function()
        child.lua_func(function()
            local eq = MiniTest.expect.equality
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.wo.virtualedit = "block"
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha beta gamma", "one two three" })
            vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("org_indent"), 0, 0, {
                virt_text = { { "   ", "Comment" } },
                virt_text_pos = "inline",
            })
            vim.api.nvim_win_set_cursor(0, { 1, 0 })
            vim.cmd("normal! \22")
            eq("\22", vim.api.nvim_get_mode().mode)
            eq(3, require("precognition.utils").get_inline_virtual_indent(0, 1))
            vim.cmd("normal! \7")
            eq("\19", vim.api.nvim_get_mode().mode)
            eq(3, require("precognition.utils").get_inline_virtual_indent(0, 1))
            vim.cmd("normal! \7")
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

            local text = ""
            for _, mark in
                ipairs(vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("precognition"), 0, -1, {
                    details = true,
                }))
            do
                for _, chunk in ipairs(mark[4].virt_lines and mark[4].virt_lines[1] or {}) do
                    text = text .. chunk[1]
                end
            end
            eq("   ^   e w        $", text)
        end)
    end)

    it("keeps full virtual lines when wrapping is disabled", function()
        child.lua_func(function()
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.o.columns = 20
            vim.wo.wrap = false
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha beta gamma delta epsilon" })
            vim.api.nvim_win_set_cursor(0, { 1, 12 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("clips wrapped virtual lines to the cursor's visual row", function()
        child.lua_func(function()
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.o.columns = 20
            vim.wo.wrap = true
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha beta gamma delta epsilon" })
            vim.api.nvim_win_set_cursor(0, { 1, 22 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("clips wrapped virtual lines to the cursor's visual row after wide characters", function()
        local virt_line = child.lua_func(function()
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.o.columns = 40
            vim.wo.wrap = true
            vim.wo.signcolumn = "no"
            vim.api.nvim_buf_set_lines(
                0,
                0,
                -1,
                false,
                { string.rep("界", 15) .. "alpha beta gamma delta epsilon", "NEXT" }
            )
            vim.api.nvim_win_set_cursor(0, { 1, 15 * 3 + 13 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

            local ns = vim.api.nvim_create_namespace("precognition")
            local extmark = vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, { details = true })[1]
            return extmark[4].virt_lines[1][1][1]
        end)

        eq(" b   e w           $", virt_line)
    end)

    it("clips wrapped virtual lines to the cursor's visual row after a wide character wraps early", function()
        local virt_line = child.lua_func(function()
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.o.columns = 40
            vim.wo.wrap = true
            vim.wo.signcolumn = "no"
            vim.api.nvim_buf_set_lines(
                0,
                0,
                -1,
                false,
                { string.rep("a", 39) .. "界" .. string.rep("b", 37) .. " gamma delta epsilon", "NEXT" }
            )
            vim.api.nvim_win_set_cursor(0, { 1, 39 + 3 + 37 + 1 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

            local ns = vim.api.nvim_create_namespace("precognition")
            local extmark = vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, { details = true })[1]
            return extmark[4].virt_lines[1][1][1]
        end)

        -- The hint line does not model the filler cell left by the early wrap,
        -- so only the choice of segment is asserted here.
        eq(true, vim.endswith(virt_line, "$"))
    end)

    it("clips wrapped virtual lines to the first row of a character that straddles the wrap", function()
        local virt_line = child.lua_func(function()
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.o.columns = 40
            vim.wo.wrap = true
            vim.wo.signcolumn = "no"
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { string.rep("a", 39) .. "\1 beta gamma", "NEXT" })
            vim.api.nvim_win_set_cursor(0, { 1, 39 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

            local ns = vim.api.nvim_create_namespace("precognition")
            local extmark = vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, { details = true })[1]
            return extmark[4].virt_lines[1][1][1]
        end)

        eq("b", vim.trim(virt_line))
    end)

    it("clips wrapped virtual lines to the last row of a tab that straddles the wrap", function()
        local virt_line = child.lua_func(function()
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.o.columns = 42
            vim.wo.wrap = true
            vim.wo.signcolumn = "no"
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { string.rep("a", 41) .. "\tbeta gamma", "NEXT" })
            vim.api.nvim_win_set_cursor(0, { 1, 41 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

            local ns = vim.api.nvim_create_namespace("precognition")
            local extmark = vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, { details = true })[1]
            return extmark[4].virt_lines[1][1][1]
        end)

        eq(true, vim.endswith(virt_line, "$"))
    end)

    it("clips wrapped virtual lines to the first row of a listed tab wider than the window", function()
        local virt_line = child.lua_func(function()
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.o.columns = 12
            vim.wo.wrap = true
            vim.wo.signcolumn = "no"
            vim.wo.list = true
            vim.wo.listchars = "tab:> "
            vim.bo.tabstop = 16
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "aaa\talpha beta gamma", "NEXT" })
            vim.api.nvim_win_set_cursor(0, { 1, 3 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

            local ns = vim.api.nvim_create_namespace("precognition")
            local extmark = vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, { details = true })[1]
            return extmark[4].virt_lines[1][1][1]
        end)

        eq("b", vim.trim(virt_line))
    end)

    it("screenshots clipped wrapped virtual lines with preserved chunk highlights", function()
        child.lua_func(function()
            require("precognition").setup()
            vim.o.columns = 20
            vim.wo.wrap = true
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha beta gamma delta epsilon" })
            vim.api.nvim_win_set_cursor(0, { 1, 22 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("virtual line text color can be customised", function()
        child.lua_func(function()
            require("precognition").setup({
                targetedMotionHints = { enabled = false },
                highlightColor = { link = "Function" },
            })
            vim.api.nvim_buf_set_lines(
                0,
                0,
                -1,
                false,
                { "Hello World this is a test", "line 2", "", "line 4", "", "line 6" }
            )
            vim.api.nvim_win_set_cursor(0, { 1, 1 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("virtual line can be customised without a link", function()
        child.lua_func(function()
            require("precognition").setup({
                targetedMotionHints = { enabled = false },
                highlightColor = { foreground = "#ff0000", background = "#00ff00" },
            })
            vim.api.nvim_buf_set_lines(
                0,
                0,
                -1,
                false,
                { "Hello World this is a test", "line 2", "", "line 4", "", "line 6" }
            )
            vim.api.nvim_win_set_cursor(0, { 1, 1 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("does not display blank full-width virtual lines when blank virtual lines are disabled", function()
        child.lua_func(function()
            require("precognition").setup({
                showBlankVirtLine = false,
                highlightFullVirtLine = true,
                targetedMotionHints = { enabled = false },
                hints = {
                    Caret = { prio = 0 },
                    w = { prio = 0 },
                    b = { prio = 0 },
                    e = { prio = 0 },
                    W = { prio = 0 },
                    B = { prio = 0 },
                    E = { prio = 0 },
                    MatchingPair = { prio = 0 },
                    Zero = { prio = 0 },
                    Dollar = { prio = 0 },
                },
            })
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "Hello" })
            vim.api.nvim_win_set_cursor(0, { 1, 0 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("pads full-width virtual lines to the text area", function()
        child.lua_func(function()
            local precognition = require("precognition")
            precognition.setup({ targetedMotionHints = { enabled = false }, highlightFullVirtLine = true })
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "Hello World" })
            vim.wo.number = true
            vim.wo.signcolumn = "yes"
            vim.api.nvim_win_set_cursor(0, { 1, 0 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("preserves highlight groups through a colorscheme change", function()
        child.lua_func(function()
            local eq = MiniTest.expect.equality
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            vim.cmd.colorscheme("default")
            local hl = vim.api.nvim_get_hl(0, { name = "PrecognitionHighlight" })
            eq(false, vim.tbl_isempty(hl))
        end)
    end)

    it("aligns hints on lines containing NUL bytes", function()
        child.lua_func(function()
            local eq = MiniTest.expect.equality
            require("precognition").setup({ targetedMotionHints = { enabled = false } })
            -- Lua strings with NUL bytes reach vim.fn as Blobs, which used to raise E976.
            -- A NUL is drawn as ^@ (two cells), so hints after it must shift by one cell.
            local cases = {
                { line = "foo\0bar baz", col = 0, hints = { w = "w", W = "W", E = "E" } },
                { line = "\0abc def", col = 1, hints = { w = "w", e = "e", b = "b" } },
            }
            for _, case in ipairs(cases) do
                vim.api.nvim_buf_set_lines(0, 0, -1, false, { case.line })
                vim.api.nvim_win_set_cursor(0, { 1, case.col })
                vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })

                local virt_text
                for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })) do
                    if mark[4].virt_lines then
                        virt_text = ""
                        for _, chunk in ipairs(mark[4].virt_lines[1]) do
                            virt_text = virt_text .. chunk[1]
                        end
                    end
                end
                eq(type(virt_text), "string")

                for label, keys in pairs(case.hints) do
                    vim.api.nvim_win_set_cursor(0, { 1, case.col })
                    vim.cmd("normal! " .. keys)
                    -- hints sit on the first cell of their target; virtcol(".") gives the last
                    eq({ label, vim.fn.virtcol(".", true)[1] }, { label, (virt_text:find(label, 1, true)) })
                end
            end
        end)
    end)
end)

describe("Gutter Priority", function()
    before_each(function()
        child.restart({ "-u", "scripts/minimal_init.lua" })
    end)
    after_each(function()
        if child.is_running() then
            child.stop()
        end
    end)

    it("0 priority item is not added", function()
        child.lua_func(function()
            require("precognition").setup({
                targetedMotionHints = { enabled = false },
                gutterHints = { G = { text = "G", prio = 0 } },
            })
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "ABC", "DEF", "", "GHI", "", "JKL", "", "MNO" })
            vim.api.nvim_win_set_cursor(0, { 4, 0 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)

    it("higher priority item replaces", function()
        child.lua_func(function()
            require("precognition").setup({
                targetedMotionHints = { enabled = false },
                gutterHints = {
                    G = { text = "G", prio = 3 },
                    gg = { text = "gg", prio = 100 },
                    NextParagraph = { text = "}", prio = 2 },
                    PrevParagraph = { text = "{", prio = 1 },
                },
            })
            vim.api.nvim_buf_set_lines(0, 0, -1, false, { "ABC" })
            vim.api.nvim_win_set_cursor(0, { 1, 0 })
            vim.api.nvim_exec_autocmds("CursorMoved", { group = "precognition" })
        end)
        ss(child.get_screenshot())
    end)
end)
