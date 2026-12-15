# Psych Engine PS4

OpenOrbis build pipeline to package Psych Engine into a PS4 .pkg for consoles with homebrew enabled.

Requirements: OpenOrbis PS4 Toolchain with OO_PS4_TOOLCHAIN set, clang/clang++ and ld.lld (LLVM 12), Haxe with hxcpp, .NET runtime, Linux/macOS/WSL.

Build: cd ps4 && make

Output: ps4/build/IV0000-PSYC00001_00-PSYCHENGINE00000.pkg

make hx compiles the Haxe code with hxcpp into a static lib and copies it to ps4/lib.
make pkg links every .cpp in ps4/src and every .a in ps4/lib into the eboot and builds the pkg.
make shadps4 creates ps4/build/shadps4 with eboot.bin, the .elf, sce_sys/param.sfo and icon0.png. Add that folder as a game in shadPS4 and boot it. Assets placed in that folder are visible to the game as /app0.

Still missing to run Psych for real:
1. Lime native backend (window, GL, audio, input) ported to OpenOrbis, for example on top of SDL-PS4
2. Compile the Haxe code of the engine with hxcpp using the OpenOrbis clang and output a static lib into ps4/lib
3. LuaJIT in interpreter mode, without JIT
4. Disable hxvlc and hxdiscord_rpc in this build
5. Assets and mods read from /app0
