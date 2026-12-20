{ pkgs, nvf, ... }:
let
  configModule = { lib, ... }: let
    inherit (lib.generators) mkLuaInline;
  in {
    config.vim = {
      viAlias = false;
      vimAlias = true;

      git.enable = true;

      utility.oil-nvim = {
        enable = true;
        gitStatus.enable = true;
      };

      luaConfigRC.syland-theme = ''
        dofile("${./nvim/syland-theme.lua}")
      '';

      options = {
        # The rendered length
        tabstop = 2;
        # The length you indent with >>
        shiftwidth = 2;
      };

      binds.whichKey.enable = true;
      fzf-lua.enable = true; # reuses the fzf binary already installed via programs.fzf
      statusline.lualine.enable = true;
      treesitter.enable = true;
      autocomplete.nvim-cmp.enable = true;

      lsp = {
        enable = true;
        formatOnSave = true;
      };

      languages = {
        nix.enable = true;
        markdown = {
          enable = true;
          extensions.render-markdown-nvim.enable = true;
        };
        csharp = {
          enable = true; # DscSimulation and future .NET work
          lsp.servers = [ "roslyn-ls" ];
          extensions.roslyn-nvim.enable = true;
          format.type = [ "csharpier" ];
        };
        rust.enable = true;
        python.enable = true;
        go.enable = true;
        # nvf folds JS+TS into one module (its own description literally
        # says "Typescript/Javascript language support") -- there's no
        # separate nvf languages.javascript option, unlike devenv's
        # per-project devenv.nix template (home/syland-context.nix's
        # create), which has two distinct modules and enables both.
        typescript.enable = true;
        java.enable = true;
      };

      # Auto-registers as an nvim-cmp source since autocomplete.nvim-cmp.enable
      # is already on above -- no separate wiring needed for that part.
      snippets.luasnip = {
        enable = true;
        customSnippets.snipmate.cs = [
          { trigger = "sout"; description = "Console.WriteLine"; body = "Console.WriteLine($0);"; }
          { trigger = "prop"; description = "Auto property"; body = "public $1 $2 { get; set; }"; }
          { trigger = "ctor"; description = "Constructor"; body = "public $1($2)\n{\n    $0\n}"; }
          { trigger = "class"; description = "Class with field, ctor, method"; body = "public class $1\n{\n    private readonly $2 _$3;\n\n    public $1($2 $3)\n    {\n        _$3 = $3;\n    }\n\n    public $4 $5()\n    {\n        $0\n    }\n}"; }
          { trigger = "interface"; description = "Interface"; body = "public interface I$1\n{\n    $2 $3();\n    $0\n}"; }
          { trigger = "main"; description = "Program with Main"; body = "namespace $1;\n\npublic class Program\n{\n    public static void Main(string[] args)\n    {\n        $0\n    }\n}"; }
        ];
      };

      # Keybinds (<leader>db toggle breakpoint, <leader>dc continue,
      # <leader>dgi/dgo/dgj step into/out/over, <leader>du toggle UI, ...)
      # come from nvf's own nvim-dap module, not declared here.
      debugger.nvim-dap = {
        enable = true;
        ui.enable = true;
        adapters.netcoredbg = {
          type = "executable";
          command = "${pkgs.netcoredbg}/bin/netcoredbg";
          args = [ "--interpreter=vscode" ];
        };
        configurations.cs = [
          {
            type = "netcoredbg";
            request = "launch";
            name = "Launch (prompt for dll)";
            program = mkLuaInline ''
              function()
                return vim.fn.input('Path to dll: ', vim.fn.getcwd() .. '/bin/Debug/', 'file')
              end
            '';
            cwd = "\${workspaceFolder}";
          }
        ];
      };

      # claudecode.nvim: implements the real WebSocket/MCP protocol
      # Claude Code's official IDE integrations use (writes
      # ~/.claude/ide/*.lock, the `claude` CLI -- already installed
      # via programs.claude-code in home/shell.nix -- auto-connects
      # to it). Live selection/file/cursor context sync and native
      # diffs, not just a terminal wrapper. Depends on snacks.nvim.
      extraPlugins = {
        snacks-nvim = {
          package = pkgs.vimPlugins.snacks-nvim;
          setup = "require('snacks').setup({})";
        };
        claudecode-nvim = {
          package = pkgs.vimPlugins.claudecode-nvim;
          setup = "require('claudecode').setup({})";
          after = [ "snacks-nvim" ];
        };
      };

      # Claude keymaps taken from claudecode.nvim's own README.
      keymaps = [
        {
          key = "<leader>ac";
          mode = "n";
          desc = "Toggle Claude";
          action = "<cmd>ClaudeCode<cr>";
        }
        {
          key = "<leader>af";
          mode = "n";
          desc = "Focus Claude";
          action = "<cmd>ClaudeCodeFocus<cr>";
        }
        {
          key = "<leader>ab";
          mode = "n";
          desc = "Add current buffer";
          action = "<cmd>ClaudeCodeAdd %<cr>";
        }
        {
          key = "<leader>as";
          mode = "v";
          desc = "Send selection";
          action = "<cmd>ClaudeCodeSend<cr>";
        }
        {
          key = "<leader>aa";
          mode = "n";
          desc = "Accept Claude diff";
          action = "<cmd>ClaudeCodeDiffAccept<cr>";
        }
        {
          key = "<leader>ad";
          mode = "n";
          desc = "Deny Claude diff";
          action = "<cmd>ClaudeCodeDiffDeny<cr>";
        }
        {
          key = "<leader>tt";
          mode = "n";
          lua = true;
          desc = "Run project tests (devenv test)";
          action = ''function() vim.cmd("botright 15split | terminal devenv test") vim.cmd("startinsert") end'';
        }
        {
          key = "<leader>tr";
          mode = "n";
          lua = true;
          # `scripts.run` isn't a devenv CLI built-in (unlike `test`), so it
          # has to go through `devenv shell <cmd>` -- devenv's own generic
          # "run this one-shot command inside the project environment"
          # invocation -- rather than a bare `devenv run`.
          desc = "Run project (devenv shell run)";
          action = ''function() vim.cmd("botright 15split | terminal devenv shell run") vim.cmd("startinsert") end'';
        }
        {
          key = "<leader>e";
          mode = "n";
          desc = "File explorer";
          action = "<cmd>Oil<cr>";
        }
        {
          key = "<leader>ff";
          mode = "n";
          desc = "File files";
          action = "<cmd>FzfLua files<cr>";
        }
        {
          key = "<leader>fs";
          mode = "n";
          lua = true;
          desc = "Find snippets for this filetype";
          action = ''
            function()
              local ls = require('luasnip')
              local avail = ls.available()[vim.bo.filetype] or {}
              local by_label = {}
              local entries = {}
              for _, s in ipairs(avail) do
                local label = s.trigger .. "\t" .. table.concat(s.description or {}, " ")
                by_label[label] = s.id
                table.insert(entries, label)
              end
              table.sort(entries)
              require('fzf-lua').fzf_exec(entries, {
                prompt = "Snippets> ",
                actions = {
                  ["default"] = function(selected)
                    local id = by_label[selected[1]]
                    if id then ls.snip_expand(ls.get_id_snippet(id)) end
                  end,
                },
              })
            end
          '';
        }
        {
          key = "<leader>gh";
          mode = "n";
          desc = "Toggle git hunk signs";
          lua = true;
          action = "function() require('gitsigns').toggle_signs() end";
        }
        {
          # Fugitive keybinds
          key = "<leader>gs";
          mode = "n";
          desc = "Git status";
          action = "<cmd>Git<cr>";
        }
        {
          key = "<leader>gd";
          mode = "n";
          desc = "Diff current file against index";
          action = "<cmd>Gvdiffsplit<cr>";
        }
        {
          key = "<leader>gl";
          mode = "n";
          desc = "File history log";
          action = "<cmd>Gclog<cr>";
        }
        {
          key = "<leader>gp";
          mode = "n";
          desc = "Git push";
          action = "<cmd>Git push<cr>";
        }
        {
          key = "<leader>gP";
          mode = "n";
          desc = "Git pull";
          action = "<cmd>Git pull<cr>";
        }
      ];
    };
  };

  customNeovim = nvf.lib.neovimConfiguration {
    inherit pkgs; # reuse the already-pinned global pkgs, not a second nixpkgs evaluation
    modules = [ configModule ];
  };
in
{
  home.packages = [ customNeovim.neovim ];
  # The standalone installation route has no defaultEditor convenience
  # option (that's specific to nvf's home-manager-module mode), so set
  # it explicitly.
  home.sessionVariables.EDITOR = "nvim";
}
