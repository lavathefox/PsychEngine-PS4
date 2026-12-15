package flixel.tweens;

class FlxEase
{
	public static function linear(t:Float):Float return t;
	public static function quadIn(t:Float):Float return t * t;
	public static function quadOut(t:Float):Float return -t * (t - 2);
	public static function quadInOut(t:Float):Float return t <= 0.5 ? t * t * 2 : 1 - (--t) * t * 2;
	public static function cubeIn(t:Float):Float return t * t * t;
	public static function cubeOut(t:Float):Float return 1 + (--t) * t * t;
	public static function cubeInOut(t:Float):Float return t <= 0.5 ? t * t * t * 4 : 1 + (--t) * t * t * 4;
	public static function sineIn(t:Float):Float return -Math.cos(Math.PI / 2 * t) + 1;
	public static function sineOut(t:Float):Float return Math.sin(Math.PI / 2 * t);
	public static function sineInOut(t:Float):Float return -Math.cos(Math.PI * t) / 2 + 0.5;
	public static function expoOut(t:Float):Float return t == 1 ? 1 : 1 - Math.pow(2, -10 * t);
	public static function backOut(t:Float):Float return 1 - (--t) * t * (-2.70158 * t - 1.70158);
}
