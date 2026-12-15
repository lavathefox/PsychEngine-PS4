# Psych Engine PS4

OpenOrbis build pipeline to package Psych Engine into a PS4 .pkg for consoles with homebrew enabled.

Requirements: OpenOrbis PS4 Toolchain with OO_PS4_TOOLCHAIN set, clang/clang++ and ld.lld (LLVM 12), .NET runtime, Linux/macOS/WSL.

Build: cd ps4 && make

Output: ps4/build/IV0000-PSYC00001_00-PSYCHENGINE000000.pkg

Every .cpp in ps4/src is compiled and every .a in ps4/lib is linked into the eboot.

Still missing to run Psych for real:
1. Lime native backend (window, GL, audio, input) ported to OpenOrbis, for example on top of SDL-PS4
2. Compile the Haxe code with hxcpp using the OpenOrbis clang and output a static lib into ps4/lib
3. LuaJIT in interpreter mode, without JIT
4. Disable hxvlc and hxdiscord_rpc in this build
5. Assets and mods read from /app0
