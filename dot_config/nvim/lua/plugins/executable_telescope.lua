return {
    {
        "nvim-telescope/telescope.nvim",

        -- Use the latest stable Telescope release
        version = "*",

        dependencies = {
            "nvim-lua/plenary.nvim",
            "nvim-telescope/telescope-ui-select.nvim",
        },

        config = function()
            local telescope = require("telescope")
            local builtin = require("telescope.builtin")
            local themes = require("telescope.themes")

            telescope.setup({
                extensions = {
                    ["ui-select"] = themes.get_dropdown({}),
                },
            })

            telescope.load_extension("ui-select")

            vim.keymap.set(
                "n",
                "<leader>ff",
                builtin.find_files,
                { desc = "Find files" }
            )

            vim.keymap.set(
                "n",
                "<leader>fg",
                builtin.live_grep,
                { desc = "Live grep" }
            )

            vim.keymap.set(
                "n",
                "<leader>fb",
                builtin.buffers,
                { desc = "Find buffers" }
            )

            vim.keymap.set(
                "n",
                "<leader>fh",
                builtin.help_tags,
                { desc = "Help tags" }
            )
        end,
    },
}
