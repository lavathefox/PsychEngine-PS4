package flixel.animation;

class FlxAnimationController
{
	public var curAnim(default, null):FlxAnimation;
	public var finished(default, null):Bool = true;
	public var paused:Bool = false;
	public var frameIndex(default, null):Int = 0;
	public var frameName(get, never):String;
	public var finishCallback:String->Void;
	var parent:FlxSprite;
	var anims:Map<String, FlxAnimation> = new Map();
	var acc:Float = 0;

	public function new(parent:FlxSprite)
	{
		this.parent = parent;
	}

	function get_frameName():String
	{
		if (curAnim == null || curAnim.frames.length == 0) return null;
		return curAnim.frames[frameIndex];
	}

	public function addByPrefix(name:String, prefix:String, fps:Float = 30, looped:Bool = true):Void
	{
		if (parent.atlas == null) return;
		var names = [];
		for (k in parent.atlas.frames.keys()) if (StringTools.startsWith(k, prefix)) names.push(k);
		names.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		anims.set(name, new FlxAnimation(name, names, fps, looped));
	}

	public function addByIndices(name:String, prefix:String, indices:Array<Int>, postfix:String = "", fps:Float = 30, looped:Bool = true):Void
	{
		var names = [for (i in indices) prefix + StringTools.lpad(Std.string(i), "0", 4) + postfix];
		anims.set(name, new FlxAnimation(name, names, fps, looped));
	}

	public function exists(name:String):Bool
	{
		return anims.exists(name);
	}

	public function play(name:String, force:Bool = false):Void
	{
		var a = anims.get(name);
		if (a == null) return;
		if (!force && curAnim == a && !finished) return;
		curAnim = a;
		frameIndex = 0;
		acc = 0;
		finished = false;
	}

	public function update(dt:Float):Void
	{
		if (curAnim == null || finished || paused || curAnim.fps <= 0) return;
		acc += dt;
		var step = 1 / curAnim.fps;
		while (acc >= step && !finished)
		{
			acc -= step;
			frameIndex++;
			if (frameIndex >= curAnim.frames.length)
			{
				if (curAnim.looped) frameIndex = 0;
				else
				{
					frameIndex = curAnim.frames.length - 1;
					finished = true;
					if (finishCallback != null) finishCallback(curAnim.name);
				}
			}
		}
	}
}
