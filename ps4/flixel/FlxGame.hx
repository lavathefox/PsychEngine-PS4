package flixel;

import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;

class FlxGame
{
	public static var fixedStep:Float = 0;

	public var state(default, null):FlxState;
	@:allow(flixel.FlxG)
	var requestedState:FlxState;
	var initialState:Class<FlxState>;
	var gameWidth:Int;
	var gameHeight:Int;
	var last:Float = 0;

	public function new(width:Int, height:Int, initialState:Class<FlxState>)
	{
		gameWidth = width;
		gameHeight = height;
		this.initialState = initialState;
	}

	public function run():Void
	{
		var status = Ps4.init();
		Sys.println("ps4 init: " + status);
		FlxG.init(this, gameWidth, gameHeight);
		requestedState = Type.createInstance(initialState, []);
		last = Sys.time();
		while (true) step();
	}

	function step():Void
	{
		var now = Sys.time();
		var dt = fixedStep > 0 ? fixedStep : Math.min(now - last, 0.1);
		last = now;
		FlxG.elapsed = dt;
		Ps4.padPoll();
		FlxG.pad.update();
		if (requestedState != null)
		{
			var next = requestedState;
			requestedState = null;
			if (state != null) state.destroy();
			FlxTween.clear();
			FlxTimer.clear();
			FlxG.camera = new FlxCamera();
			state = next;
			state.create();
		}
		FlxTimer.updateAll(dt);
		FlxTween.updateAll(dt);
		state.stepUpdate(dt);
		Ps4.clear(FlxG.camera.bgColor & 0xFFFFFF);
		state.stepDraw();
		Ps4.present();
	}
}
