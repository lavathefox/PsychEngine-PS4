package flixel;

import flixel.input.FlxPad;
import flixel.math.FlxRandom;
import flixel.sound.FlxSoundFrontEnd;

class FlxG
{
	public static var width(default, null):Int = 1280;
	public static var height(default, null):Int = 720;
	public static var elapsed:Float = 0;
	public static var game(default, null):FlxGame;
	public static var camera:FlxCamera;
	public static var pad:FlxPad;
	public static var sound:FlxSoundFrontEnd;
	public static var random:FlxRandom = new FlxRandom();
	public static var state(get, never):FlxState;

	static function get_state():FlxState
	{
		return game.state;
	}

	@:allow(flixel.FlxGame)
	static function init(g:FlxGame, w:Int, h:Int):Void
	{
		game = g;
		width = w;
		height = h;
		elapsed = 0;
		camera = new FlxCamera();
		pad = new FlxPad();
		sound = new FlxSoundFrontEnd();
	}

	public static function switchState(next:FlxState):Void
	{
		game.requestedState = next;
	}

	public static function resetState():Void
	{
		game.requestedState = Type.createInstance(Type.getClass(game.state), []);
	}
}
