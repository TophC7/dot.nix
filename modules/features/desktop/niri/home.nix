# Common Niri Home Manager configuration for desktop hosts.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;

  transformToName =
    t:
    if t == 1 then
      "90"
    else if t == 2 then
      "180"
    else if t == 3 then
      "270"
    else
      "normal";

  monitorOutputs = map (monitor: {
    output =
      {
        _args = [ monitor.name ];
        mode = "${toString monitor.width}x${toString monitor.height}@${toString (monitor.refreshRate + 0.0)}";
        scale = monitor.scale;
        transform = transformToName monitor.transform;
        position._props = {
          inherit (monitor) x y;
        };
      }
      // lib.optionalAttrs (!monitor.enabled) {
        off = { };
      }
      // lib.optionalAttrs (monitor.vrr or false) {
        variable-refresh-rate = { };
      }
      // lib.optionalAttrs (monitor.primary or false) {
        focus-at-startup = { };
      };
  }) (config.monitors or [ ]);
in
{
  imports = lib.fs.scanPaths ./home;

  home.packages = [
    inputs.anker-c200.packages.${system}.anker-c200
  ];

  wayland.windowManager.niri = {
    enable = lib.mkDefault true;
    package = lib.mkDefault pkgs.niri;
    xwaylandSatellitePackage = lib.mkDefault pkgs.xwayland-satellite;
    # Portals are configured system-wide in modules/features/desktop/niri/nixos.nix.
    portalPackage = lib.mkDefault null;

    settings = {
      input = {
        keyboard.xkb = {
          layout = lib.mkDefault "us";
          options = lib.mkDefault "terminate:ctrl_alt_bksp,lv3:ralt_switch,compose:menu";
        };

        touchpad = {
          tap = { };
          natural-scroll = { };
          dwt = { };
        };
      };

      prefer-no-csd = { };

      xwayland-satellite.path = lib.mkDefault (lib.getExe pkgs.xwayland-satellite);

      layout = {
        gaps = lib.mkDefault 8;
        center-focused-column = lib.mkDefault "never";

        preset-column-widths._children = lib.mkDefault [
          { proportion = 0.25; }
          { proportion = 0.35; }
          { proportion = 0.5; }
          { proportion = 0.65; }
          { proportion = 0.90; }
          { proportion = 1.0; }
        ];

        default-column-width.proportion = lib.mkDefault 0.5;

        border.off = { };

        focus-ring.width = lib.mkDefault 4;

        tab-indicator = {
          position = lib.mkDefault "left";
          width = lib.mkDefault 4;
          gap = lib.mkDefault 8;
          hide-when-single-tab = { };
          place-within-column = { };
        };
      };

      animations = {
        slowdown = lib.mkDefault 1.0;

        window-open = {
          curve = lib.mkDefault "ease-out-quad";
          duration-ms = lib.mkDefault 150;
        };

        window-close = {
          curve = lib.mkDefault "ease-out-quad";
          duration-ms = lib.mkDefault 150;
        };

        window-movement.spring._props = {
          damping-ratio = lib.mkDefault 1.0;
          stiffness = lib.mkDefault 800;
          epsilon = lib.mkDefault 0.0001;
        };

        workspace-switch.spring._props = {
          damping-ratio = lib.mkDefault 1.0;
          stiffness = lib.mkDefault 1000;
          epsilon = lib.mkDefault 0.0001;
        };
      };

      screenshot-path = lib.mkDefault "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png";

      _children = lib.mkIf (monitorOutputs != [ ]) monitorOutputs;
    };
  };
}
