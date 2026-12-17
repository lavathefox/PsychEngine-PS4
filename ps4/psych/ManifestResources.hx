package;

import haxe.io.Path;
import lime.utils.AssetLibrary;
import lime.utils.AssetManifest;
import lime.utils.Assets;
import sys.FileSystem;
import sys.io.File;

@:access(lime.utils.Assets)
@:keep
class ManifestResources
{
	public static var preloadLibraries:Array<AssetLibrary>;
	public static var preloadLibraryNames:Array<String>;
	public static var rootPath:String;

	static final RENAMES:Array<Array<String>> = [
		["assets/week_assets/", "assets/"],
		["assets/secrets/", "assets/shared/"],
		["assets/translations/", "assets/"],
		["assets/base_game/", "assets/"]
	];

	static final TEXT_EXTENSIONS:Array<String> = [
		"json", "jsonc", "txt", "xml", "hscript", "hx", "hxs", "frag", "vert", "glsl", "csv", "srt", "md", "lua", "ini", "yaml", "yml", "html"
	];

	static final IMAGE_EXTENSIONS:Array<String> = ["png", "jpg", "jpeg", "gif", "bmp"];
	static final SOUND_EXTENSIONS:Array<String> = ["ogg", "wav", "flac", "opus"];
	static final FONT_EXTENSIONS:Array<String> = ["ttf", "otf"];

	static final FALLBACK_FONT_NAMES:Array<String> = [
		"Courier New", "Courier", "Menlo", "Monaco", "Arial", "Helvetica", "Times New Roman", "_sans", "_serif", "_typewriter", "Nokia Cellphone FC Small",
		"Noto Sans Regular", "Noto Serif Regular", "Noto Mono"
	];

	static var fileCount:Int = 0;

	public static function init(config:Dynamic):Void
	{
		preloadLibraries = [];
		preloadLibraryNames = [];

		rootPath = ApplicationMain.DATA_ROOT;
		if (config != null && Reflect.hasField(config, "rootPath"))
		{
			rootPath = Path.addTrailingSlash(Reflect.field(config, "rootPath"));
		}

		var started = haxe.Timer.stamp();
		fileCount = 0;
		var assetsRoot = rootPath + "assets";
		var indexFile = rootPath + "assets_index.txt";

		var paths:Array<String> = [];
		var source = "index";
		if (FileSystem.exists(indexFile))
		{
			for (line in File.getContent(indexFile).split("\n"))
			{
				var path = StringTools.trim(line);
				if (StringTools.startsWith(path, "assets/")) paths.push(path);
			}
		}
		if (paths.length == 0)
		{
			source = "folder scan";
			if (FileSystem.exists(assetsRoot) && FileSystem.isDirectory(assetsRoot)) scan(assetsRoot, "assets", paths);
			try
			{
				File.saveContent(indexFile, paths.join("\n"));
			}
			catch (e:Dynamic)
			{
				CrashLog.step("psych: could not write " + indexFile + ": " + Std.string(e));
			}
		}

		var ids:Map<String, String> = [];
		for (path in paths)
		{
			if (skipped(path) || isRenamed(path)) continue;
			ids.set(path, path);
		}
		for (rule in RENAMES)
		{
			for (path in paths)
			{
				if (skipped(path) || !StringTools.startsWith(path, rule[0])) continue;
				ids.set(rule[1] + path.substr(rule[0].length), path);
			}
		}

		var entries:Array<Dynamic> = [];
		for (id => path in ids) entries.push(entry(id, path));

		register("default", entries);

		var fonts = 0;
		for (asset in entries)
		{
			if (asset.type != "FONT") continue;
			try
			{
				var font = openfl.text.Font.fromFile(rootPath + asset.path);
				if (font != null)
				{
					openfl.text.Font.registerFont(font);
					var byName:Map<String, openfl.text.Font> = @:privateAccess openfl.text.Font.__fontByName;
					byName.set(asset.id, font);
					var cache = openfl.utils.Assets.cache;
					if (cache != null) cache.setFont(asset.id, font);
					fonts++;
				}
			}
			catch (e:Dynamic)
			{
				CrashLog.step("psych: font " + asset.path + " could not be registered: " + Std.string(e));
			}
		}

		registerFallbackFonts(entries);
		CrashLog.step("psych: " + fileCount + " assets, " + fonts + " fonts, scanned in " + Math.round((haxe.Timer.stamp() - started) * 1000) + " ms ("
			+ source + ") from " + assetsRoot);
	}

	static function skipped(path:String):Bool
	{
		return Path.extension(path).toLowerCase() == "mp3";
	}

	static function isRenamed(path:String):Bool
	{
		for (rule in RENAMES)
		{
			if (StringTools.startsWith(path, rule[0])) return true;
		}
		return false;
	}

	static function registerFallbackFonts(entries:Array<Dynamic>):Void
	{
		var fallbackPath:String = null;
		for (preferred in ["vcr.ttf", "Inconsolata-Regular.ttf"])
		{
			for (asset in entries)
			{
				if (asset.type == "FONT" && Path.withoutDirectory(asset.path) == preferred)
				{
					fallbackPath = rootPath + asset.path;
					break;
				}
			}
			if (fallbackPath != null) break;
		}
		if (fallbackPath == null)
		{
			CrashLog.step("psych: no fallback font found, device font names stay unresolved");
			return;
		}

		var registered:Array<openfl.text.Font> = @:privateAccess openfl.text.Font.__registeredFonts;
		var byName:Map<String, openfl.text.Font> = @:privateAccess openfl.text.Font.__fontByName;
		var added:Array<String> = [];
		for (name in FALLBACK_FONT_NAMES)
		{
			var taken = byName.exists(name);
			if (!taken && registered != null)
			{
				for (font in registered)
				{
					if (font != null && font.fontName == name)
					{
						taken = true;
						break;
					}
				}
			}
			if (taken) continue;
			try
			{
				var font = openfl.text.Font.fromFile(fallbackPath);
				if (font == null) continue;
				font.fontName = name;
				openfl.text.Font.registerFont(font);
				byName.set(name, font);
				added.push(name);
			}
			catch (e:Dynamic)
			{
				CrashLog.step("psych: fallback font " + name + " could not be registered: " + Std.string(e));
			}
		}
		CrashLog.step("psych: fallback font " + Path.withoutDirectory(fallbackPath) + " registered as " + added.join(", "));
	}

	static function register(name:String, entries:Array<Dynamic>):Void
	{
		var manifest = new AssetManifest();
		manifest.name = name;
		manifest.rootPath = rootPath;
		manifest.version = 2;
		manifest.libraryArgs = [];
		manifest.libraryType = null;
		manifest.assets = entries;

		var library = AssetLibrary.fromManifest(manifest);
		if (library == null)
		{
			CrashLog.step("psych: asset library " + name + " could not be created");
			return;
		}

		Assets.registerLibrary(name, library);
		preloadLibraries.push(library);
	}

	static function scan(folder:String, prefix:String, paths:Array<String>):Void
	{
		for (name in FileSystem.readDirectory(folder))
		{
			if (name.charAt(0) == ".") continue;
			var full = folder + "/" + name;
			if (FileSystem.isDirectory(full)) scan(full, prefix + "/" + name, paths);
			else paths.push(prefix + "/" + name);
		}
	}

	static function entry(id:String, path:String):Dynamic
	{
		fileCount++;
		return {
			id: id,
			path: path,
			type: typeOf(path)
		};
	}

	static function typeOf(path:String):String
	{
		var extension = Path.extension(path).toLowerCase();
		if (IMAGE_EXTENSIONS.indexOf(extension) >= 0) return "IMAGE";
		if (SOUND_EXTENSIONS.indexOf(extension) >= 0) return (path.indexOf("/music/") >= 0 || path.indexOf("/songs/") >= 0) ? "MUSIC" : "SOUND";
		if (FONT_EXTENSIONS.indexOf(extension) >= 0) return "FONT";
		if (TEXT_EXTENSIONS.indexOf(extension) >= 0) return "TEXT";
		return "BINARY";
	}
}
