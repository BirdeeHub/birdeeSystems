{moduleNamespace, inputs, util, ...}: let
  fonts = pkgs: small: with pkgs; [
    nerd-fonts.go-mono
    fira-code
    nerd-fonts.fira-mono
    openmoji-color
    noto-fonts-color-emoji
  ] ++ (if small then [] else [
    open-fonts
    xkcd-font
  ]);
in {
  flake.modules.nixos.theme = {pkgs, config, lib, ...}:
  let
    cfg = config.${moduleNamespace}.theme;
  in
  {
    _file = ./module.nix;
    options.${moduleNamespace}.theme = {
      enable = lib.mkEnableOption "power management dependencies";
    };
    config = lib.mkIf cfg.enable {
      qt.platformTheme = "gtk2";
      programs.dconf.enable = true;
      fonts.packages = fonts pkgs true;
      fonts.fontconfig = {
        enable = true;
        defaultFonts = {
          serif = [ "GoMono Nerd Font Mono" "FiraCode" ];
          sansSerif = [ "FiraCode Nerd Font Mono" "FiraCode" ];
          monospace = [ "FiraCode Nerd Font Mono"  "FiraCode" ];
          emoji = [ "OpenMoji Color" "OpenMoji" "Noto Color Emoji" ];
        };
      };
      fonts.fontDir.enable = true;
    };
  };
  flake.modules.hjem.theme = { name, config, pkgs, lib, ... }: let
    cfg = config.${moduleNamespace}.theme;
  in {
    imports = [ (import ./hjem-font.nix { inherit util moduleNamespace; }) ];
    options.${moduleNamespace}.theme = {
      enable = lib.mkEnableOption "theme management";
    };
    config.${moduleNamespace}.font = lib.mkIf cfg.enable {
      enable = true;
      packages = fonts pkgs false;
    };
  };
  flake.modules.homeManager.theme = {pkgs, config, lib, ...}:
  let
    cfg = config.${moduleNamespace}.theme;
  in
  {
    _file = ./module.nix;
    options.${moduleNamespace}.theme = {
      enable = lib.mkEnableOption "theme management";
    };
    config = lib.mkIf cfg.enable {
      home.packages = fonts pkgs false;
      fonts.fontconfig.enable = true;

      home.pointerCursor.package = pkgs.phinger-cursors;
      home.pointerCursor.name = "phinger-cursors";
      home.pointerCursor.enable = true;
      home.pointerCursor.gtk.enable = true;
      home.pointerCursor.x11.enable = true;
      home.pointerCursor.x11.defaultCursor = "phinger-cursors";
      home.pointerCursor.dotIcons.enable = true;

      gtk.theme.package = pkgs.adw-gtk3;
      gtk.gtk4.theme = config.gtk.theme;
      gtk.theme.name = "adw-gtk3-dark";
      gtk.font.name = "Sans";
      gtk.font.size = 11;
      gtk.enable = true;

      qt.enable = true;
      qt.platformTheme.name = "gtk3";
      qt.style.package = pkgs.adwaita-qt;
      qt.style.name = "adwaita-qt";

      # gtk.gtk3.extraCss = '''';
      # gtk.gtk3.extraConfig = {};
      # gtk.gtk4.extraCss = '''';
      # gtk.gtk4.extraConfig = {};

      gtk.iconTheme.package = pkgs.beauty-line-icon-theme;
      gtk.iconTheme.name = "BeautyLine";
    };
  };
}
