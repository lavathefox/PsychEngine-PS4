package flixel;

import flixel.math.FlxPoint;

class FlxObject extends FlxBasic
{
	public var x:Float;
	public var y:Float;
	public var width:Float;
	public var height:Float;
	public var velocity:FlxPoint = new FlxPoint();
	public var scrollFactor:FlxPoint = new FlxPoint(1, 1);

	public function new(x:Float = 0, y:Float = 0, width:Float = 0, height:Float = 0)
	{
		super();
		this.x = x;
		this.y = y;
		this.width = width;
		this.height = height;
	}

	override public function update(elapsed:Float):Void
	{
		x += velocity.x * elapsed;
		y += velocity.y * elapsed;
	}

	public function screenCenter():FlxObject
	{
		x = (FlxG.width - width) / 2;
		y = (FlxG.height - height) / 2;
		return this;
	}
}
