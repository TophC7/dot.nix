# Niri blur and window rules.
_: {
  wayland.windowManager.niri.extraConfig = ''
    blur {
      passes 4
      offset 3.0
      noise 0.2
      saturation 1.5
    }

    window-rule {
      background-effect {
        blur true
        xray false
      }
      geometry-corner-radius 8.0 8.0 8.0 8.0
      opacity 0.97
      clip-to-geometry true
      draw-border-with-background false
    }

    // Code editor
    window-rule {
      match app-id="^code-url-handler$"
      match app-id="^code$"
      default-column-width { proportion 0.65; }
    }

    // Browsers
    window-rule {
      match app-id="^firefox$"
      match app-id="zen-alpha"
      match app-id="zen-beta"
      match app-id="zen"
      match app-id="^helium$"
      exclude title="^Extension:.*"
      default-column-width { proportion 0.65; }
    }

    // Extensions
    window-rule {
      match title="^Extension:.*"
      clip-to-geometry true
      open-floating true
      open-focused true
      default-column-width { proportion 0.20; }
      default-window-height { proportion 0.40; }
    }

    // Communication apps
    window-rule {
      match app-id="^discord$"
      match app-id="^vesktop$"
      match app-id="^org.telegram.desktop$"
      match app-id="^TelegramDesktop$"
      default-column-width { proportion 1.0; }
    }

    // File manager & Terminal
    window-rule {
      match app-id="^org.gnome.Nautilus$"
      match app-id="^com.mitchellh.ghostty$"
      match title="^ghostty$"
      default-column-width { proportion 0.40; }
      default-window-height { proportion 0.40; }
      open-floating true
    }

    // Common dialogs
    window-rule {
      match title="^(Open|Save|File|Folder).*$"
      match title="^(Open File|Save File|Save As).*$"
      match app-id="^org\\.gnome\\.Calculator$"
      match app-id="^pavucontrol$"
      match app-id="^nm-connection-editor$"
      match app-id="^blueman-manager$"
      match app-id="^xdg-desktop-portal.*$"
      open-floating true
    }

    // Proton Pass
    window-rule {
      match app-id="^Proton Pass$"
      open-floating true
      default-column-width { fixed 1080; }
      default-window-height { fixed 960; }
    }

    // Proton Authenticator
    window-rule {
      match app-id="^proton-authenticator$"
      open-floating true
      default-column-width { fixed 1080; }
      default-window-height { fixed 960; }
    }

    // Picture-in-Picture
    window-rule {
      match title="^Picture.in.Picture$"
      match title="^Picture in Picture$"
      open-floating true
      default-column-width { fixed 640; }
      default-window-height { fixed 360; }
    }

    // Display calibration (DisplayCAL & ArgyllCMS)
    window-rule {
      match title="^TestWin$"
      open-floating true
      default-column-width { fixed 400; }
      default-window-height { fixed 400; }
    }
    window-rule {
      match app-id="^displaycal$"
      match title="^DisplayCAL.*$"
      match title="^Interactive display adjustment.*$"
      open-floating true
      default-column-width { fixed 850; }
      default-window-height { fixed 750; }
    }

    // Gaming
    window-rule {
      match app-id="^\\.?gamescope"
      match app-id="^steam_app_"
      match app-id="\\.exe$"
      match app-id="^HytaleClient$"
      match title="^Minecraft"
      match title="^Risk of Rain 2"
      exclude app-id=".*Minecraft\\*.*"
      default-column-width { proportion 1.0; }
      open-fullscreen true
      variable-refresh-rate true
      inhibit-shortcuts true
    }
  '';
}
