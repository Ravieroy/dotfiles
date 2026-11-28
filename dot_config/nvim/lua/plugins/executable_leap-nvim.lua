return {
    url = "https://codeberg.org/andyg/leap.nvim",

    keys = {
        {
            "s",
            "<Plug>(leap)",
            mode = { "n", "x", "o" },
            desc = "Leap",
        },
        {
            "S",
            "<Plug>(leap-from-window)",
            mode = "n",
            desc = "Leap across windows",
        },
    },
}
