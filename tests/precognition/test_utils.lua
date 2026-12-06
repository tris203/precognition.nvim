local eq = MiniTest.expect.equality
local neq = MiniTest.expect.no_equality

describe("utils", function()
    it("debounces repeated calls with the latest arguments", function()
        local result
        local debounced = require("precognition.utils").debounce_trailing(function(value)
            result = value
        end, 100)

        debounced("first")
        debounced("second")

        local ok = vim.wait(500, function()
            return result == "second"
        end)

        neq(false, ok)
        eq("second", result)
    end)

    describe("sanitise_nul", function()
        local utils = require("precognition.utils")

        it("keeps character length, byte length and display width", function()
            local raw = "a\0b\0"
            local line = utils.sanitise_nul(raw)
            eq(#raw, #line)
            eq(4, vim.fn.strcharlen(line))
            -- a NUL is drawn as ^@, two cells
            eq(1 + 2 + 1 + 2, vim.fn.strdisplaywidth(line))
        end)

        it("leaves lines without a NUL untouched", function()
            eq("foo bar", utils.sanitise_nul("foo bar"))
        end)

        it("moves like a NUL next to any kind of character", function()
            -- One character from each class the hints treat differently. The prepend
            -- characters (U+0600, U+0604, U+06DD, U+070F) join a following non-ASCII
            -- character into one grapheme cluster, which a NUL never does.
            local neighbours = {
                "a",
                "_",
                ".",
                " ",
                "\t",
                "\u{00E9}",
                "\u{00B7}",
                "\u{2022}",
                "\u{2068}",
                "\u{FF20}",
                "\u{4E00}",
                "\u{3042}",
                "\u{1F52D}",
                "\u{0301}",
                "\u{0600}",
                "\u{0604}",
                "\u{06DD}",
                "\u{070F}",
            }
            local motions = require("precognition.motions").get_motions()
            local keys = {
                { key = "w", fn = motions.next_word_boundary, big = false },
                { key = "W", fn = motions.next_word_boundary, big = true },
                { key = "e", fn = motions.end_of_word, big = false },
                { key = "E", fn = motions.end_of_word, big = true },
                { key = "b", fn = motions.prev_word_boundary, big = false },
                { key = "B", fn = motions.prev_word_boundary, big = true },
            }

            local buf = vim.api.nvim_create_buf(false, true)
            local previous = vim.api.nvim_get_current_buf()
            vim.api.nvim_set_current_buf(buf)

            local mismatches = {}
            for _, left in ipairs(neighbours) do
                for _, right in ipairs(neighbours) do
                    local raw = left .. "\0" .. right
                    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { raw })
                    local line = utils.sanitise_nul(raw)
                    for cursor = 1, vim.fn.strcharlen(line) do
                        for _, motion in ipairs(keys) do
                            vim.fn.setcursorcharpos(1, cursor)
                            vim.cmd({ cmd = "normal", bang = true, args = { motion.key } })
                            local real = vim.fn.getcursorcharpos(0)[3]
                            local sim = motion.fn(line, cursor, vim.fn.strcharlen(line), motion.big)
                            -- 0 means the sim found no destination: the cursor stayed put
                            if sim ~= 0 and sim ~= real then
                                table.insert(
                                    mismatches,
                                    ("%s from %d on U+%04X NUL U+%04X: real %d, sim %d"):format(
                                        motion.key,
                                        cursor,
                                        vim.fn.char2nr(left),
                                        vim.fn.char2nr(right),
                                        real,
                                        sim
                                    )
                                )
                            end
                        end
                    end
                end
            end

            vim.api.nvim_set_current_buf(previous)
            vim.api.nvim_buf_delete(buf, { force = true })
            -- The first few are enough to see the pattern
            eq({}, vim.list_slice(mismatches, 1, 5))
        end)

        it("keeps f/t hints and ; and , repeat hints on the real characters of a NUL line", function()
            local motions = require("precognition.motions").get_motions()
            -- A real @ and a real fullwidth @ next to a NUL: the stand-in must not be
            -- confused with either as a search target
            local lines = { "a\0b@c", "a\u{FF20}b\0c\u{FF20}", "x\0y\0x\0y" }

            local buf = vim.api.nvim_create_buf(false, true)
            local previous = vim.api.nvim_get_current_buf()
            vim.api.nvim_set_current_buf(buf)

            local mismatches = {}
            local function check(what, hint_col, real_col)
                if hint_col ~= real_col then
                    table.insert(mismatches, ("%s: hint %d, real %d"):format(what, hint_col, real_col))
                end
            end

            for _, raw in ipairs(lines) do
                vim.api.nvim_buf_set_lines(buf, 0, -1, false, { raw })
                local line = utils.sanitise_nul(raw)
                local line_len = vim.fn.strcharlen(line)

                -- Every character the user could search for, whether or not it is offered as a hint
                local typed, seen = {}, {}
                for _, char in ipairs(vim.fn.split(line, "\\zs")) do
                    if char ~= "\1" and not seen[char] then
                        seen[char] = true
                        table.insert(typed, char)
                    end
                end

                for cursor = 1, line_len do
                    for key, targeted in pairs(motions.targeted_motions) do
                        for _, hint in ipairs(targeted(line, cursor, line_len)) do
                            vim.fn.setcursorcharpos(1, cursor)
                            vim.cmd({ cmd = "normal", bang = true, args = { key .. hint.label } })
                            local where = ("%s%s from %d on %s"):format(key, hint.label, cursor, vim.inspect(raw))
                            check(where, hint.col, vim.fn.getcursorcharpos(0)[3])
                        end

                        for _, char in ipairs(typed) do
                            vim.fn.setcursorcharpos(1, cursor)
                            vim.cmd({ cmd = "normal", bang = true, args = { key .. char } })
                            local landed = vim.fn.getcursorcharpos(0)[3]
                            local charsearch = vim.fn.getcharsearch()
                            local where = ("%s%s from %d on %s"):format(key, char, cursor, vim.inspect(raw))
                            local repeats =
                                motions.repeat_targeted_motion_hints(line, landed, line_len, nil, charsearch)
                            for _, repeat_hint in ipairs(repeats) do
                                vim.fn.setcursorcharpos(1, landed)
                                vim.cmd({ cmd = "normal", bang = true, args = { repeat_hint.label } })
                                local repeated = vim.fn.getcursorcharpos(0)[3]
                                check(where .. " then " .. repeat_hint.label, repeat_hint.col, repeated)
                            end
                        end
                    end
                end
            end

            vim.api.nvim_set_current_buf(previous)
            vim.api.nvim_buf_delete(buf, { force = true })
            eq({}, vim.list_slice(mismatches, 1, 5))
        end)
    end)

    describe("get_inline_virtual_indent", function()
        local utils = require("precognition.utils")
        local bufnr
        local winid

        before_each(function()
            bufnr = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "alpha beta gamma" })
            vim.api.nvim_win_set_buf(0, bufnr)
            winid = vim.api.nvim_get_current_win()
        end)

        after_each(function()
            if vim.api.nvim_buf_is_valid(bufnr) then
                vim.api.nvim_buf_delete(bufnr, { force = true })
            end
        end)

        local function add_extmark(col, virt_text, virt_text_pos, opts)
            local ns = vim.api.nvim_create_namespace("test_inline_virtual_indent")
            vim.api.nvim_buf_set_extmark(
                bufnr,
                ns,
                0,
                col,
                vim.tbl_extend("force", {
                    virt_text = virt_text,
                    virt_text_pos = virt_text_pos or "inline",
                }, opts or {})
            )
        end

        it("is zero without virtual text", function()
            eq(0, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("measures leading inline virtual text", function()
            add_extmark(0, { { "     ", "Comment" } })
            eq(5, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("sums multiple leading chunks", function()
            add_extmark(0, { { "  ", "Comment" }, { "   ", "Comment" } })
            eq(5, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("measures the display width of wide leading text", function()
            add_extmark(0, { { "界界", "Comment" } })
            eq(4, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("measures a tab in leading text as the cells it is drawn in", function()
            add_extmark(0, { { "  ", "Comment" }, { "\t", "Comment" } })
            -- Inline virtual text draws a tab as a control character, not up to the next
            -- tabstop. Neovim 0.13 draws it as ^I (two cells); earlier versions as one.
            local tab_cells = vim.fn.has("nvim-0.13") == 1 and 2 or 1
            eq(2 + tab_cells, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("measures leading inline virtual text under virtualedit", function()
            vim.wo[winid].virtualedit = "all"
            add_extmark(0, { { "   ", "Comment" } })
            local width = utils.get_inline_virtual_indent(winid, 1)
            vim.wo[winid].virtualedit = ""
            eq(3, width)
        end)

        it("measures leading inline virtual text before a lone character", function()
            vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "界" })
            add_extmark(0, { { "   ", "Comment" } })
            eq(3, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("measures leading inline virtual text before a composed character", function()
            vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "a\204\129lpha" })
            add_extmark(0, { { "   ", "Comment" } })
            eq(3, utils.get_inline_virtual_indent(winid, 1))

            vim.wo[winid].virtualedit = "all"
            local width = utils.get_inline_virtual_indent(winid, 1)
            vim.wo[winid].virtualedit = ""
            eq(3, width)
        end)

        it("is zero on an empty line", function()
            vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "" })
            add_extmark(0, { { "   ", "Comment" } })
            eq(0, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("ignores leading text absorbed by a leading tab", function()
            vim.bo[bufnr].tabstop = 8
            vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "\talpha" })
            add_extmark(0, { { "   ", "Comment" } })
            eq(0, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("ignores leading text hidden by an invalidated extmark", function()
            add_extmark(0, { { "   ", "Comment" } }, "inline", { end_col = 5, invalidate = true })
            vim.api.nvim_buf_set_text(bufnr, 0, 0, 0, 5, { "" })
            eq(0, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("ignores virtual text that is not inline", function()
            add_extmark(0, { { "     ", "Comment" } }, "eol")
            eq(0, utils.get_inline_virtual_indent(winid, 1))
        end)

        it("ignores inline virtual text after the line origin", function()
            add_extmark(6, { { "     ", "Comment" } })
            eq(0, utils.get_inline_virtual_indent(winid, 1))
        end)
    end)
end)
