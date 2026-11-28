return {
    {
        "nvim-treesitter/nvim-treesitter",

        -- The current nvim-treesitter does not support lazy loading
        lazy = false,

        -- Update parsers whenever the plugin is updated
        build = ":TSUpdate",

        config = function()
            local treesitter = require("nvim-treesitter")

            treesitter.setup({})

            -- Install the parsers automatically
            treesitter.install({
                "lua",
                "vim",
                "vimdoc",
                "query",
                "bash",
                "json",
                "markdown",
                "markdown_inline",
            })

            -- Enable Tree-sitter highlighting
            vim.api.nvim_create_autocmd("FileType", {
                pattern = {
                    "lua",
                    "vim",
                    "vimdoc",
                    "query",
                    "bash",
                    "sh",
                    "json",
                    "markdown",
                },
                callback = function()
                    vim.treesitter.start()
                end,
            })
        end,
    },
}
