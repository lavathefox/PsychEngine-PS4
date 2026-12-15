package flixel;

import flixel.math.FlxPoint;

class FlxCamera
{
	public var scroll:FlxPoint = new FlxPoint();
	public var zoom:Float = 1;
	public var bgColor:Int = 0xFF000000;
	public var scaleFactor(get, never):Float;

	public function new() {}

	function get_scaleFactor():Float
	{
		return zoom * Ps4.width() / FlxG.width;
	}

	public function toX(wx:Float, sf:Float = 1):Float
	{
		return ((wx - scroll.x * sf - FlxG.width / 2) * zoom + FlxG.width / 2) * Ps4.width() / FlxG.width;
	}

	public function toY(wy:Float, sf:Float = 1):Float
	{
		return ((wy - scroll.y * sf - FlxG.height / 2) * zoom + FlxG.height / 2) * Ps4.height() / FlxG.height;
	}
}
