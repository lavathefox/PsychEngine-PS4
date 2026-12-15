package flixel.input;

class FlxPad
{
	var cur:Int = 0;
	var prev:Int = 0;

	public function new() {}

	@:allow(flixel.FlxGame)
	function update():Void
	{
		prev = cur;
		cur = Ps4.buttons();
	}

	public function pressed(mask:Int):Bool return (cur & mask) != 0;
	public function justPressed(mask:Int):Bool return (cur & mask) != 0 && (prev & mask) == 0;
	public function justReleased(mask:Int):Bool return (cur & mask) == 0 && (prev & mask) != 0;

	public function axis(i:Int):Float
	{
		var v = Ps4.axis(i);
		if (i >= 4) return v / 255;
		var n = (v - 128) / 128;
		return Math.abs(n) < 0.1 ? 0 : n;
	}
}
