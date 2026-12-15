package flixel.util;

class FlxTimer
{
	static var list:Array<FlxTimer> = [];

	public var active:Bool = false;
	public var finished(default, null):Bool = false;
	public var time(default, null):Float = 1;
	public var loops(default, null):Int = 1;
	public var loopsLeft(default, null):Int = 0;
	public var elapsedLoops(get, never):Int;
	var callback:FlxTimer->Void;
	var acc:Float = 0;

	public function new() {}

	function get_elapsedLoops():Int
	{
		return loops - loopsLeft;
	}

	public function start(time:Float = 1, ?callback:FlxTimer->Void, loops:Int = 1):FlxTimer
	{
		this.time = time;
		this.callback = callback;
		this.loops = loops;
		loopsLeft = loops;
		acc = 0;
		finished = false;
		active = true;
		if (list.indexOf(this) < 0) list.push(this);
		return this;
	}

	public function cancel():Void
	{
		active = false;
		list.remove(this);
	}

	public function destroy():Void
	{
		cancel();
		callback = null;
	}

	function step(dt:Float):Void
	{
		acc += dt;
		while (active && acc >= time)
		{
			acc -= time;
			if (loops > 0) loopsLeft--;
			if (loops > 0 && loopsLeft <= 0)
			{
				finished = true;
				active = false;
				list.remove(this);
			}
			if (callback != null) callback(this);
			if (time <= 0) break;
		}
	}

	public static function updateAll(dt:Float):Void
	{
		for (t in list.copy()) if (t.active) t.step(dt);
	}

	public static function clear():Void
	{
		for (t in list) t.active = false;
		list = [];
	}
}
