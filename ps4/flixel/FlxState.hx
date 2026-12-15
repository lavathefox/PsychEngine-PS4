package flixel;

import flixel.group.FlxGroup;

class FlxState extends FlxTypedGroup<FlxBasic>
{
	public var persistentUpdate:Bool = false;
	public var persistentDraw:Bool = true;
	public var subState(default, null):FlxSubState;

	public function new() { super(); }

	public function create():Void {}

	public function openSubState(sub:FlxSubState):Void
	{
		closeSubState();
		subState = sub;
		sub.parentState = this;
		sub.create();
	}

	public function closeSubState():Void
	{
		if (subState == null) return;
		var s = subState;
		subState = null;
		s.destroy();
	}

	public function stepUpdate(dt:Float):Void
	{
		var s = subState;
		if (s == null) update(dt);
		else
		{
			if (persistentUpdate) update(dt);
			s.stepUpdate(dt);
		}
	}

	public function stepDraw():Void
	{
		var s = subState;
		if (s == null || persistentDraw) draw();
		if (s != null) s.stepDraw();
	}
}
