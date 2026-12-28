# Shared Niri keybindings.
{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) system;
  zen-browser = inputs.zen-browser.packages.${system}.beta;
  axome = inputs.axome.packages.${system}.default;
in
{
  wayland.windowManager.niri.settings = {
    input = {
      mod-key = "Super";
      mod-key-nested = "Alt";
    };

    binds = {
      # Applications
      "Mod+G".spawn = [ (lib.getExe pkgs.ghostty) ];
      "Mod+E".spawn = [ (lib.getExe axome) ];
      "Mod+W".spawn = [ (lib.getExe zen-browser) ];
      # Helium creates this separate profile on first launch.
      "Mod+Alt+W".spawn = [
        (lib.getExe pkgs.helium)
        "--profile-directory=work"
      ];
      "Mod+F".spawn = [ (lib.getExe pkgs.nautilus) ];

      # Session
      "Ctrl+Alt+Delete".quit = { };
      "Ctrl+Super+Delete".spawn = [
        "loginctl"
        "terminate-user"
        "$USER"
      ];
      # This keyboard sends grave for its Escape key while a modifier is held.
      # Niri clamps workspace index 255 to its final, always-empty workspace.
      "Alt+Escape" = {
        _props = {
          allow-inhibiting = false;
          hotkey-overlay-title = "Escape Pointer Capture";
          repeat = false;
        };
        focus-workspace = 255;
      };
      "Mod+Space".toggle-overview = { };
      "Mod+F1".show-hotkey-overlay = { };

      # Window and column management
      "Mod+Q".close-window = { };
      "Mod+D".center-column = { };
      "Mod+P".toggle-window-floating = { };
      "Mod+S".toggle-column-tabbed-display = { };

      # Focus: left/right crosses monitors; up/down crosses workspaces.
      "Mod+C".focus-column-or-monitor-left = { };
      "Mod+B".focus-column-or-monitor-right = { };
      "Mod+T".focus-window-or-workspace-up = { };
      "Mod+V".focus-window-or-workspace-down = { };

      # Move windows across columns, monitors, and workspaces.
      "Mod+Ctrl+C".consume-or-expel-window-left-or-monitor-left = { };
      "Mod+Ctrl+B".consume-or-expel-window-right-or-monitor-right = { };
      "Mod+Ctrl+T".move-window-up-or-to-workspace-up = { };
      "Mod+Ctrl+V".move-window-down-or-to-workspace-down = { };

      # Resize
      "Mod+Alt+C".switch-preset-column-width-back = { };
      "Mod+Alt+B".switch-preset-column-width = { };
      "Mod+Alt+T".set-window-height = "+10%";
      "Mod+Alt+V".set-window-height = "-10%";
      "Mod+Shift+F" = {
        _props.allow-inhibiting = false;
        fullscreen-window = { };
      };

      # Screenshots
      "Print".screenshot = { };
      "Shift+Print".screenshot-window = { };
      "Mod+Print".screenshot-screen = { };

      # Media
      "XF86AudioRaiseVolume".spawn = [
        "${pkgs.pamixer}/bin/pamixer"
        "-i"
        "5"
      ];
      "XF86AudioLowerVolume".spawn = [
        "${pkgs.pamixer}/bin/pamixer"
        "-d"
        "5"
      ];
      "XF86AudioMute".spawn = [
        (lib.getExe pkgs.pamixer)
        "-t"
      ];
      "XF86AudioMicMute".spawn = [
        (lib.getExe pkgs.pamixer)
        "--default-source"
        "-t"
      ];
      "XF86AudioPlay".spawn = [
        "${pkgs.playerctl}/bin/playerctl"
        "play-pause"
      ];
      "XF86AudioNext".spawn = [
        "${pkgs.playerctl}/bin/playerctl"
        "next"
      ];
      "XF86AudioPrev".spawn = [
        "${pkgs.playerctl}/bin/playerctl"
        "previous"
      ];
    };
  };
}
