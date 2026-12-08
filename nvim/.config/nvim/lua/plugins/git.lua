vim.pack.add({ "https://github.com/lewis6991/gitsigns.nvim" })

local gs = require("gitsigns")

gs.setup({
    attach_to_untracked = true,

    on_attach = function(bufnr)
        local map = function(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
        end

        -- visual モード時の選択範囲
        local function sel()
            return { vim.fn.line("v"), vim.fn.line(".") }
        end

        map("n", "<Leader>gs", function()
            gs.stage_hunk()
        end, "Git: Stage (Unstage) Hunk")

        map("x", "<Leader>gs", function()
            gs.stage_hunk(sel())
        end, "Git: Stage (Unstage) Selection")

        map("n", "<Leader>gx", function()
            gs.reset_hunk()
        end, "Git: Reset Hunk")

        map("x", "<Leader>gx", function()
            gs.reset_hunk(sel())
        end, "Git: Reset Selection")

        map("n", "<Leader>go", function()
            gs.preview_hunk_inline()
        end, "Git: Preview Hunk Inline")

        map("n", "<Leader>gb", function()
            gs.toggle_current_line_blame()
        end, "Git: Toggle Line Blame")

        -- wrap は既定で 'wrapscan' に従うため、上にハンクが無いと末尾へ回り込む。
        -- 'wrapscan' に依らず末尾/先頭で止める。
        map("n", "]c", function()
            gs.nav_hunk("next", { target = "all", wrap = false })
        end, "Git: Next Hunk")

        map("n", "[c", function()
            gs.nav_hunk("prev", { target = "all", wrap = false })
        end, "Git: Previous Hunk")
    end,
})
