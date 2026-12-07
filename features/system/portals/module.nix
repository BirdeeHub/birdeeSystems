{ inputs, util, moduleNamespace, ... }:
let
  name = "portals";
in
{
  flake.modules.nixos.${name} = { pkgs, config, lib, ... }: let
    cfg = config.${moduleNamespace}.${name};
  in {
    options.${moduleNamespace}.${name} = {
      enable = lib.mkEnableOption name;
    };
    config = lib.mkIf cfg.enable {
      xdg.portal.enable = true;
      xdg.portal.extraPortals = with pkgs; [
        xdg-desktop-portal
        xdg-desktop-portal-gtk
        xdg-dbus-proxy
      ];
      xdg.portal.config.common.default = "*";

      security.polkit.enable = true;
      programs.gdk-pixbuf.modulePackages = with pkgs; [
        gdk-pixbuf
        librsvg
      ];

      services.udisks2.enable = true;
      services.gnome.glib-networking.enable = true;
      services.gvfs.enable = true;

      environment.pathsToLink = [
        "/share/gtksourceview-3.0"
        "/share/gtksourceview-4.0"
      ];
    };
  };
}
