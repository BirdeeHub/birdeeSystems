{util, moduleNamespace, ... }:
{ name, config, pkgs, lib, ... }: let
  cfg = config.${moduleNamespace}.font;
  stringable = util.wlib.types.stringable;
in {
  options.${moduleNamespace}.font = {
    enable = lib.mkEnableOption "font management";
    xdg-includes = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = ''
        on most distros it will already include `~/.config/fontconfig/conf.d` for you
        but you could add such a directory here like `[ "fontconfig/conf.d" ]`
      '';
    };
    includes = lib.mkOption {
      type = lib.types.listOf stringable;
      default = [
        # on most distros this will also include ~/.config/fontconfig/conf.d
        "/etc/fonts/conf.d"
      ];
    };
    packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [];
    };
  };
  config = lib.mkIf cfg.enable {
    xdg.config.files."fontconfig/conf.d/05-birdee-generated.conf".source = let
      xdg-includes = pkgs.writeText "birdee-xdg-fc-file" (util.FC-XDG-XML-includes cfg.xdg-includes);
    in pkgs.makeFontsConf {
      fontDirectories = cfg.packages;
      includes = lib.optional (cfg.xdg-includes != []) xdg-includes ++ cfg.includes;
    };
  };
}
