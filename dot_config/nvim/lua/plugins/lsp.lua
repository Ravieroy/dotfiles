return {
    ---------------------------------------------------------------------------
    -- LSP servers and Mason
    ---------------------------------------------------------------------------
    {
        "mason-org/mason-lspconfig.nvim",

        dependencies = {
            {
                "mason-org/mason.nvim",
                opts = {},
            },

            "neovim/nvim-lspconfig",
            "hrsh7th/cmp-nvim-lsp",
        },

        config = function()
            local capabilities =
                require("cmp_nvim_lsp").default_capabilities()

            -------------------------------------------------------------------
            -- Language-server configuration
            -------------------------------------------------------------------

            local servers = {
                ----------------------------------------------------------------
                -- Python
                ----------------------------------------------------------------
                pyright = {
                    settings = {
                        python = {
                            analysis = {
                                typeCheckingMode = "basic",
                                autoImportCompletions = true,
                                autoSearchPaths = true,
                                useLibraryCodeForTypes = true,
                            },
                        },
                    },
                },

                ----------------------------------------------------------------
                -- Julia
                ----------------------------------------------------------------
                julials = {},

                ----------------------------------------------------------------
                -- Lua
                ----------------------------------------------------------------
                lua_ls = {
                    settings = {
                        Lua = {
                            runtime = {
                                version = "LuaJIT",
                            },

                            diagnostics = {
                                globals = {
                                    "vim",
                                },
                            },

                            workspace = {
                                checkThirdParty = false,

                                library = {
                                    vim.env.VIMRUNTIME,
                                },
                            },

                            telemetry = {
                                enable = false,
                            },
                        },
                    },
                },
            }

            -------------------------------------------------------------------
            -- Register each server with Neovim
            -------------------------------------------------------------------

            for server_name, server_config in pairs(servers) do
                server_config.capabilities = capabilities

                vim.lsp.config(server_name, server_config)
            end

            -------------------------------------------------------------------
            -- Install and automatically enable the servers
            -------------------------------------------------------------------

            require("mason-lspconfig").setup({
                ensure_installed = {
                    "pyright",
                    "julials",
                    "lua_ls",
                },

                automatic_enable = true,
            })

            -------------------------------------------------------------------
            -- Diagnostic appearance
            -------------------------------------------------------------------

            vim.diagnostic.config({
                virtual_text = true,
                signs = true,
                underline = true,
                update_in_insert = false,
                severity_sort = true,

                float = {
                    border = "rounded",
                    source = true,
                },
            })

            -------------------------------------------------------------------
            -- LSP key mappings
            -------------------------------------------------------------------

            vim.api.nvim_create_autocmd("LspAttach", {
                callback = function(event)
                    local opts = {
                        buffer = event.buf,
                        silent = true,
                    }

                    vim.keymap.set(
                        "n",
                        "gd",
                        vim.lsp.buf.definition,
                        vim.tbl_extend("force", opts, {
                            desc = "Go to definition",
                        })
                    )

                    vim.keymap.set(
                        "n",
                        "gD",
                        vim.lsp.buf.declaration,
                        vim.tbl_extend("force", opts, {
                            desc = "Go to declaration",
                        })
                    )

                    vim.keymap.set(
                        "n",
                        "gi",
                        vim.lsp.buf.implementation,
                        vim.tbl_extend("force", opts, {
                            desc = "Go to implementation",
                        })
                    )

                    vim.keymap.set(
                        "n",
                        "gr",
                        vim.lsp.buf.references,
                        vim.tbl_extend("force", opts, {
                            desc = "Show references",
                        })
                    )

                    vim.keymap.set(
                        "n",
                        "K",
                        vim.lsp.buf.hover,
                        vim.tbl_extend("force", opts, {
                            desc = "Show documentation",
                        })
                    )

                    vim.keymap.set(
                        "n",
                        "<leader>rn",
                        vim.lsp.buf.rename,
                        vim.tbl_extend("force", opts, {
                            desc = "Rename symbol",
                        })
                    )

                    vim.keymap.set(
                        { "n", "x" },
                        "<leader>ca",
                        vim.lsp.buf.code_action,
                        vim.tbl_extend("force", opts, {
                            desc = "Code action",
                        })
                    )

                    vim.keymap.set(
                        "n",
                        "<leader>lf",
                        function()
                            vim.lsp.buf.format({
                                async = true,
                            })
                        end,
                        vim.tbl_extend("force", opts, {
                            desc = "Format file",
                        })
                    )

                    vim.keymap.set(
                        "n",
                        "<leader>e",
                        vim.diagnostic.open_float,
                        vim.tbl_extend("force", opts, {
                            desc = "Show diagnostic",
                        })
                    )

                    vim.keymap.set(
                        "n",
                        "[d",
                        function()
                            vim.diagnostic.jump({
                                count = -1,
                                float = true,
                            })
                        end,
                        vim.tbl_extend("force", opts, {
                            desc = "Previous diagnostic",
                        })
                    )

                    vim.keymap.set(
                        "n",
                        "]d",
                        function()
                            vim.diagnostic.jump({
                                count = 1,
                                float = true,
                            })
                        end,
                        vim.tbl_extend("force", opts, {
                            desc = "Next diagnostic",
                        })
                    )
                end,
            })
        end,
    },

    ---------------------------------------------------------------------------
    -- Autocompletion
    ---------------------------------------------------------------------------
    {
        "hrsh7th/nvim-cmp",

        event = "InsertEnter",

        dependencies = {
            "hrsh7th/cmp-nvim-lsp",
            "hrsh7th/cmp-buffer",
            "hrsh7th/cmp-path",

            {
                "L3MON4D3/LuaSnip",
                version = "v2.*",
            },

            "saadparwaiz1/cmp_luasnip",
        },

        config = function()
            local cmp = require("cmp")
            local luasnip = require("luasnip")

            cmp.setup({
                snippet = {
                    expand = function(args)
                        luasnip.lsp_expand(args.body)
                    end,
                },

                mapping = cmp.mapping.preset.insert({
                    ["<C-n>"] = cmp.mapping.select_next_item(),
                    ["<C-p>"] = cmp.mapping.select_prev_item(),

                    ["<C-b>"] = cmp.mapping.scroll_docs(-4),
                    ["<C-f>"] = cmp.mapping.scroll_docs(4),

                    ["<C-Space>"] = cmp.mapping.complete(),
                    ["<C-e>"] = cmp.mapping.abort(),

                    ["<CR>"] = cmp.mapping.confirm({
                        select = false,
                    }),

                    ["<Tab>"] = cmp.mapping(function(fallback)
                        if cmp.visible() then
                            cmp.select_next_item()
                        elseif luasnip.expand_or_jumpable() then
                            luasnip.expand_or_jump()
                        else
                            fallback()
                        end
                    end, {
                        "i",
                        "s",
                    }),

                    ["<S-Tab>"] = cmp.mapping(function(fallback)
                        if cmp.visible() then
                            cmp.select_prev_item()
                        elseif luasnip.jumpable(-1) then
                            luasnip.jump(-1)
                        else
                            fallback()
                        end
                    end, {
                        "i",
                        "s",
                    }),
                }),

                sources = cmp.config.sources({
                    {
                        name = "nvim_lsp",
                    },
                    {
                        name = "luasnip",
                    },
                    {
                        name = "path",
                    },
                }, {
                    {
                        name = "buffer",
                    },
                }),

                window = {
                    completion = cmp.config.window.bordered(),
                    documentation = cmp.config.window.bordered(),
                },
            })
        end,
    },
}
