{ pkgs, ... }@args: pkgs.callPackage ({
  pkgs
  , lib
  , stdenv
  , lua ? pkgs.lua5_2
  , extraLuaPackages ? (lpkgs: with lpkgs; [ luafilesystem cjson osenv shelly inspect filewatcher ])
  , toPass ? {}
  , ...
}: stdenv.mkDerivation {
  name = "i3Monager";
  src = ./i3Monager.lua;
  phases = [ "buildPhase" ];
  buildPhase = let
    luaEnv = lua.withPackages extraLuaPackages;
    nixinfo = "package.preload[ [[nixinfo]] ] = function() return ${lib.generators.toLua { } (toPass // { extra_path = lib.makeBinPath toPass.extra_path; })} end";
  in /*bash*/''
    TEMPFILE=$(mktemp) TEMPOUTFILE=$(mktemp)
    cleanup() {
      rm -f "$TEMPFILE" "$TEMPOUTFILE" || true
    }
    trap cleanup EXIT
    echo ${lib.escapeShellArg nixinfo} > "$TEMPFILE";
    cat $src >> "$TEMPFILE"
    if [ -e "${luaEnv}/bin/luajit" ]; then
      ${luaEnv}/bin/luajit -b -d -s "$TEMPFILE" "$TEMPOUTFILE"
    else
      ${luaEnv}/bin/luac -s -o "$TEMPOUTFILE" "$TEMPFILE"
    fi
    echo '#!${luaEnv.interpreter}' > $out
    cat "$TEMPOUTFILE" >> $out
    cleanup
    chmod +x $out
  '';
}) args
