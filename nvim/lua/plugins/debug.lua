local keys = require "configs.keys"

return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      "theHamsta/nvim-dap-virtual-text",
      "mfussenegger/nvim-dap-python",
    },
    -- Keys live in keys.conf (both <Leader>d* and F5/F9/F10/F11).
    keys = keys.lazy {
      {
        "dap_continue",
        function()
          require("dap").continue()
        end,
        desc = "Debug: start / continue",
        fallback = "<Leader>dc F5",
      },
      {
        "dap_terminate",
        function()
          require("dap").terminate()
        end,
        desc = "Debug: stop",
        fallback = "<Leader>de Shift-F5",
      },
      {
        "dap_breakpoint",
        function()
          require("dap").toggle_breakpoint()
        end,
        desc = "Debug: toggle breakpoint",
        fallback = "<Leader>db F9",
      },
      {
        "dap_step_over",
        function()
          require("dap").step_over()
        end,
        desc = "Debug: step over",
        fallback = "<Leader>dj F10",
      },
      {
        "dap_step_into",
        function()
          require("dap").step_into()
        end,
        desc = "Debug: step into",
        fallback = "<Leader>dl F11",
      },
      {
        "dap_step_out",
        function()
          require("dap").step_out()
        end,
        desc = "Debug: step out",
        fallback = "<Leader>dk Shift-F11",
      },
      {
        "dap_breakpoint_cond",
        function()
          local cond = vim.fn.input "Breakpoint condition: "
          if cond ~= "" then
            require("dap").set_breakpoint(cond)
          end
        end,
        desc = "Debug: conditional breakpoint",
        fallback = "<Leader>dd",
      },
      {
        "dap_run_last",
        function()
          require("dap").run_last()
        end,
        desc = "Debug: run last session",
        fallback = "<Leader>dr",
      },
      {
        "dap_ui",
        function()
          require "dap"
          require("dapui").toggle()
        end,
        desc = "Debug: toggle UI",
        fallback = "<Leader>du",
      },
      {
        "dap_eval",
        function()
          require "dap"
          require("dapui").eval()
        end,
        mode = { "n", "v" },
        desc = "Debug: evaluate expression",
        fallback = "<Leader>dh",
      },
    },
    config = function()
      require "configs.dap"
    end,
  },
}
