{ lib, toLuaModule, lua, util, ... }: toLuaModule (lua.stdenv.mkDerivation (finalAttrs: let
  luafinal = finalAttrs.passthru.luaModule or lua;
in {
  pname = "repl-init";
  version = "dev";
  src = ./.;
  dontUnpack = true;
  env.LUA_PATH_DIR = util.getLuaLoc luafinal.LuaPathSearchPaths;
  passAsFile = [ "nixInfo" ];
  nixInfo = /* lua */ ''
    package.add_dir(${builtins.toJSON "${placeholder "out"}/fnl"}, "fnl")
    package.add_dir(${builtins.toJSON "${placeholder "out"}/fnl"}, "fnlm")
    return setmetatable(${lib.generators.toLua {} (finalAttrs.passthru.info or {} // {
      nixOutPath = placeholder "out";
    })}, {
      __call = function(self, default, ...)
        if select('#', ...) == 0 then return default end
        local tbl = self;
        for _, key in ipairs({...}) do
          if type(tbl) ~= "table" then return default end
          tbl = tbl[key]
        end
        return (tbl ~= nil) and tbl or default
      end
    })
  '';
  buildPhase = ''
    runHook preBuild;
    mkdir -p $out/$LUA_PATH_DIR
    mkdir -p $out/fnl
    cp -r $src/fnl/. $out/fnl
    cp -r $src/lua/. $out/$LUA_PATH_DIR/
    cp $nixInfoPath $out/$LUA_PATH_DIR/nixInfo.lua
    runHook postBuild;
  '';
}))
