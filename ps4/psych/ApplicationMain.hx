package;

import sys.FileSystem;

@:access(lime.app.Application)
@:access(lime.system.System)
@:access(openfl.display.Stage)
@:access(openfl.events.UncaughtErrorEvents)
@:buildXml("<target id=\"haxe\"><lib name=\"${LIME_A}\" /></target><linker id=\"exe\"><flag value=\"--wrap=fopen\"/><flag value=\"--wrap=open\"/><flag value=\"--wrap=stat\"/><flag value=\"--wrap=lstat\"/><flag value=\"--wrap=opendir\"/><flag value=\"--wrap=mkdir\"/><flag value=\"--wrap=rmdir\"/><flag value=\"--wrap=unlink\"/><flag value=\"--wrap=remove\"/><flag value=\"--wrap=rename\"/><flag value=\"--wrap=access\"/></linker>")
@:cppFileCode('#include <unistd.h>
#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <stdarg.h>
#include <fcntl.h>
#include <dirent.h>
#include <sys/stat.h>
#include <lime/_internal/backend/native/NativeCFFI.h>
extern "C" int lime_register_prims();
extern "C" {
FILE* __real_fopen(const char*, const char*);
int __real_open(const char*, int, ...);
int __real_stat(const char*, struct stat*);
int __real_lstat(const char*, struct stat*);
DIR* __real_opendir(const char*);
int __real_mkdir(const char*, mode_t);
int __real_rmdir(const char*);
int __real_unlink(const char*);
int __real_remove(const char*);
int __real_rename(const char*, const char*);
int __real_access(const char*, int);
}
static const char* PsychPath(const char* p, char* b)
{
    if (!p || !p[0] || p[0] == 47) return p;
    while (strncmp(p, "./", 2) == 0) p += 2;
    if (!p[0] || strcmp(p, ".") == 0) return "/data/PsychNative";
    snprintf(b, 1024, "/data/PsychNative/%s", p);
    return b;
}
extern "C" {
FILE* __wrap_fopen(const char* p, const char* m) { char b[1024]; return __real_fopen(PsychPath(p, b), m); }
int __wrap_open(const char* p, int f, ...)
{
    char b[1024];
    int m = 0;
    if (f & O_CREAT) { va_list a; va_start(a, f); m = va_arg(a, int); va_end(a); }
    return __real_open(PsychPath(p, b), f, m);
}
int __wrap_stat(const char* p, struct stat* s) { char b[1024]; return __real_stat(PsychPath(p, b), s); }
int __wrap_lstat(const char* p, struct stat* s) { char b[1024]; return __real_lstat(PsychPath(p, b), s); }
DIR* __wrap_opendir(const char* p) { char b[1024]; return __real_opendir(PsychPath(p, b)); }
int __wrap_mkdir(const char* p, mode_t m) { char b[1024]; return __real_mkdir(PsychPath(p, b), m); }
int __wrap_rmdir(const char* p) { char b[1024]; return __real_rmdir(PsychPath(p, b)); }
int __wrap_unlink(const char* p) { char b[1024]; return __real_unlink(PsychPath(p, b)); }
int __wrap_remove(const char* p) { char b[1024]; return __real_remove(PsychPath(p, b)); }
int __wrap_rename(const char* o, const char* n) { char a[1024]; char b[1024]; return __real_rename(PsychPath(o, a), PsychPath(n, b)); }
int __wrap_access(const char* p, int m) { char b[1024]; return __real_access(PsychPath(p, b), m); }
}')
class ApplicationMain
{
	public static inline var DATA_ROOT:String = "/data/PsychNative/";

	static function step(message:String, level:String = "INFO"):Void
	{
		CrashLog.step(message);
		GameLog.write(level, message);
	}

	public static function main():Void
	{
		if (!FileSystem.exists(DATA_ROOT))
		{
			try FileSystem.createDirectory(DATA_ROOT) catch (e:Dynamic) {}
		}
		GameLog.init();
		GameLog.hookTrace();
		step("psych: main");
		lime.system.System.__registerEntryPoint("PsychEngine", create);
		create(null);
	}

	public static function create(config:Dynamic):Void
	{
		try
		{
			createUnsafe(config);
		}
		catch (e:Dynamic)
		{
			report("startup", e);
			throw e;
		}
	}

	static function report(where:String, e:Dynamic):Void
	{
		step("psych: UNCAUGHT ERROR during " + where + ": " + Std.string(e), "ERROR");
		for (line in haxe.CallStack.toString(haxe.CallStack.exceptionStack()).split("\n"))
		{
			if (line.length > 0) step("psych:   " + line, "ERROR");
		}
	}

	static function createUnsafe(config:Dynamic):Void
	{
		if (!FileSystem.exists(DATA_ROOT + "assets/shared"))
		{
			step("psych: " + DATA_ROOT + "assets is missing or incomplete", "ERROR");
		}

		var chdirResult:Int = untyped __cpp__("::chdir(\"/data/PsychNative\")");
		var chdirErrno:Int = untyped __cpp__("errno");

		if (!FileSystem.exists("mods"))
		{
			try FileSystem.createDirectory("mods") catch (e:Dynamic) {}
		}

		step("psych: chdir(" + DATA_ROOT + ") = " + chdirResult + ", errno " + chdirErrno + "; relative paths: assets " + FileSystem.exists("assets")
			+ ", mods " + FileSystem.exists("mods") + ", modsList.txt " + FileSystem.exists("modsList.txt"));

		final appMeta:Map<String, String> = [];
		appMeta.set("build", "1");
		appMeta.set("company", "ShadowMario");
		appMeta.set("file", "PsychEngine");
		appMeta.set("name", "Friday Night Funkin': Psych Engine");
		appMeta.set("packageName", "com.shadowmario.psychengine");
		appMeta.set("version", "1.0.4");

		step("psych: creating application");
		var app = new openfl.display.Application(appMeta);

		var attributes:lime.ui.WindowAttributes = {
			allowHighDPI: false,
			alwaysOnTop: false,
			transparent: false,
			borderless: true,
			element: null,
			frameRate: 60,
			fullscreen: true,
			height: 1080,
			hidden: false,
			maximized: false,
			minimized: false,
			parameters: {},
			resizable: false,
			title: "Friday Night Funkin': Psych Engine",
			width: 1920,
			x: 0,
			y: 0,
		};

		attributes.context = {
			antialiasing: 0,
			background: 0x000000,
			colorDepth: 32,
			depth: true,
			hardware: true,
			stencil: true,
			type: null,
			vsync: true
		};

		step("psych: creating window");
		app.createWindow(attributes);

		var stage = (cast app.window : openfl.display.Window).stage;

		var preloader = new openfl.display.Preloader(new flixel.system.FlxPreloader());
		app.preloader.onProgress.add(function(loaded, total)
		{
			@:privateAccess preloader.update(loaded, total);
		});
		app.preloader.onComplete.add(function()
		{
			@:privateAccess preloader.start();
		});
		preloader.onComplete.add(start.bind(stage));

		var closeWindow:lime.ui.Window = app.window;
		closeWindow.onClose.add(function()
		{
			GameLog.write("INFO", "window close requested by the game; ignored on PS4 (quit from the PS button)");
			closeWindow.onClose.cancel();
		}, false, 10000);

		step("psych: registering asset libraries");
		ManifestResources.init(config);

		for (library in ManifestResources.preloadLibraries)
		{
			app.preloader.addLibrary(library);
		}

		for (name in ManifestResources.preloadLibraryNames)
		{
			app.preloader.addLibraryName(name);
		}

		app.preloader.load();

		step("psych: preloader loading started, exec");
		var result = app.exec();

		lime.system.System.exit(result);
	}

	public static function start(stage:openfl.display.Stage):Void
	{
		step("psych: preloader finished, starting Main");
		try
		{
			Main.main();
			GameLog.hookTrace();

			stage.dispatchEvent(new openfl.events.Event(openfl.events.Event.RESIZE, false, false));

			if (stage.window.fullscreen)
			{
				stage.dispatchEvent(new openfl.events.FullScreenEvent(openfl.events.FullScreenEvent.FULL_SCREEN, false, false, true, true));
			}
		}
		catch (e:Dynamic)
		{
			report("Main.main", e);
			stage.__handleError(e);
		}
	}

	@:noCompletion @:dox(hide) public static function __init__()
	{
		step("psych: __init__, registering lime primitives");
		untyped __cpp__("lime_register_prims()");
		untyped __cpp__("::lime::_internal::backend::native::NativeCFFI_obj::__boot()");
		step("psych: lime primitives registered, NativeCFFI loaded");
		var init = lime.app.Application;
	}
}
