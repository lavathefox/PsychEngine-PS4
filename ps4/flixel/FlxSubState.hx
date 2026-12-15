package flixel;

class FlxSubState extends FlxState
{
	@:allow(flixel.FlxState)
	var parentState:FlxState;

	public function new() { super(); }

	public function close():Void
	{
		if (parentState != null) parentState.closeSubState();
	}
}
