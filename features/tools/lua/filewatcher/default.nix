{ toLuaModule, lua, util, ... }: toLuaModule (lua.stdenv.mkDerivation (finalAttrs: let
  luafinal = finalAttrs.passthru.luaModule or lua;
in {
  pname = "filewatcher";
  version = "dev";
  src = ./filewatcher.c;
  phases = [ "buildPhase" ];
  env.LUA_INC = "${lua}/include";
  env.LUA_CPATH_DIR = util.getLuaLoc luafinal.LuaCPathSearchPaths;
  buildPhase = ''
    runHook preBuild;
    mkdir -p $out/$LUA_CPATH_DIR
    $CC -x c -O2 -fPIC -shared -I$LUA_INC -o $out/$LUA_CPATH_DIR/filewatcher.so $src
    runHook postBuild;
  '';
}))
