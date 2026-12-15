package flixel;

class FlxBasic
{
	public var exists:Bool = true;
	public var alive:Bool = true;
	public var active:Bool = true;
	public var visible:Bool = true;

	public function new() {}

	public function update(elapsed:Float):Void {}

	public function draw():Void {}

	public function kill():Void
	{
		alive = false;
		exists = false;
	}

	public function revive():Void
	{
		alive = true;
		exists = true;
	}

	public function destroy():Void
	{
		exists = false;
	}
}
