{ config, inputs, ... }:
{
  imports = [ inputs.mix-nix.homeManagerModules.nautilus ];
  programs.nautilus = {
    enable = true;

    bookmarks = [
      {
        path = "/fast";
        name = "⚡ Fast";
      }
      {
        path = "/repo/Nix";
        name = "❄️ Nix";
      }
      {
        path = "/repo";
        name = "🪑 Repo";
      }
      {
        path = "/repo/Minecraft";
        name = "⛏️ Minecraft";
      }
      {
        path = "/steam";
        name = "🕹️ Steam";
      }
      {
        path = "/store";
        name = "🐳 Store";
      }
      {
        path = "/tank";
        name = "🫙 Tank";
      }
      {
        path = "/tank/STORAGE/Share";
        name = "🔗 Share";
      }
      { path = "${config.home.homeDirectory}/Documents"; }
      { path = "${config.home.homeDirectory}/Downloads"; }
      {
        path = "${config.home.homeDirectory}/Games";
        name = "Games";
      }
      { path = "${config.home.homeDirectory}/Pictures"; }
    ];

    folderIcons = {
      "/fast" = "folder-development";
      "/repo" = "folder-git";
      "/repo/Minecraft" = "folder-development";
      "/repo/Nix" = "folder-linux";
      "/steam" = "folder-steam";
      "/store" = "folder-docker";
      "/tank" = "folder-cd";
      "/tank/STORAGE/Share" = "folder-documents";
      "${config.home.homeDirectory}/Games" = "folder-games";
    };
  };
}
