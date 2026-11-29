# Ustawienia konta echo. Ręczna lista programów jest w configuration.nix.
{ pkgs, ... }:
{
  home.username = "echo";
  home.homeDirectory = "/home/echo";
  home.stateVersion = "26.05";

  programs.git = {
    enable = true;
    settings.user = {
      name = "mirawer";
      email = "michaljanwernik@gmail.com";
    };

    # Repozytoria uczelniane używają adresu PW.
    includes = [
      {
        condition = "gitdir:~/Szkoła/";
        contents = {
          user = {
            name = "mwernik";
            email = "michal.wernik.stud@pw.edu.pl";
          };
        };
      }
    ];
  };

  home.sessionVariables = {
    # Playwright na NixOS używa przeglądarek z Nixpkgs, nie pobranych przez npx.
    PLAYWRIGHT_BROWSERS_PATH = "${pkgs.playwright-driver.browsers}";
    PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD = "1";
  };

  # CSI u pozwala pi rozróżniać Shift+Enter i Enter wewnątrz tmuxa.
  programs.tmux = {
    enable = true;
    extraConfig = ''
      set -g extended-keys on
      set -g extended-keys-format csi-u
    '';
  };

  # ~/.config/starship.toml jest generowany — zmieniasz ustawienia tutaj.
  programs.starship = {
    enable = true;
    presets = [ "nerd-font-symbols" ];
    settings = {
      add_newline = true;
      character = {
        success_symbol = "[➜](bold green)";
        error_symbol = "[➜](bold red)";
      };
      directory.truncation_length = 3;
      cmd_duration.min_time = 2000;
      package.disabled = true;
    };
  };

  programs.bash = {
    enable = true;

    # Dotychczasowe aliasy — bez dodawania nowych.
    shellAliases = {
      btw = "echo I use nixos, btw";
      pisanie = "keybr-tui --target-wpm 80";
      cpp11 = "clang++ -std=c++11 -Wall -Weffc++ -Wextra -Wconversion -Wsign-conversion -Werror";
      cpp14 = "clang++ -std=c++14 -Wall -Weffc++ -Wextra -Wconversion -Wsign-conversion -Werror";
      cpp17 = "clang++ -std=c++17 -Wall -Weffc++ -Wextra -Wconversion -Wsign-conversion -Werror";
      cpp20 = "clang++ -std=c++20 -Wall -Weffc++ -Wextra -Wconversion -Wsign-conversion -Werror";
      cpp23 = "clang++ -std=c++23 -Wall -Weffc++ -Wextra -Wconversion -Wsign-conversion -Werror";
      cpp26 = "clang++ -std=c++26 -Wall -Weffc++ -Wextra -Wconversion -Wsign-conversion -Werror";
    };

    # pi w vaulcie, zawsze pod tmuxem potrzebnym subagentom.
    initExtra = ''
      piv() {
        if [ -n "$TMUX" ]; then
          cd "$HOME/Obsidian Vault/PI" && pi "$@"
        else
          tmux new-session -A -s vault -c "$HOME/Obsidian Vault/PI" pi "$@"
        fi
      }
    '';
  };
}
