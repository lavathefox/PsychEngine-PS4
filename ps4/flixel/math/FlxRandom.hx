package flixel.math;

class FlxRandom
{
	public function new() {}

	public function int(min:Int = 0, max:Int = 2147483647):Int
	{
		return min + Math.floor(Math.random() * (max - min + 1));
	}

	public function float(min:Float = 0, max:Float = 1):Float
	{
		return min + Math.random() * (max - min);
	}

	public function bool(chance:Float = 50):Bool
	{
		return Math.random() * 100 < chance;
	}
}
