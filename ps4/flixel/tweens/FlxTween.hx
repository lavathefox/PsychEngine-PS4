package flixel.tweens;

typedef TweenOptions =
{
	?ease:Float->Float,
	?onComplete:FlxTween->Void,
	?onUpdate:FlxTween->Void,
	?startDelay:Float
}

class FlxTween
{
	static var list:Array<FlxTween> = [];

	public var active:Bool = true;
	public var finished(default, null):Bool = false;
	public var percent(default, null):Float = 0;
	public var onComplete:FlxTween->Void;
	public var onUpdate:FlxTween->Void;
	var object:Dynamic;
	var fields:Array<String> = [];
	var starts:Array<Float> = [];
	var ends:Array<Float> = [];
	var duration:Float;
	var delayLeft:Float = 0;
	var time:Float = 0;
	var ease:Float->Float;
	var started:Bool = false;

	function new(object:Dynamic, values:Dynamic, duration:Float, options:TweenOptions)
	{
		this.object = object;
		this.duration = duration;
		ease = FlxEase.linear;
		if (options != null)
		{
			if (options.ease != null) ease = options.ease;
			onComplete = options.onComplete;
			onUpdate = options.onUpdate;
			if (options.startDelay != null) delayLeft = options.startDelay;
		}
		for (f in Reflect.fields(values))
		{
			fields.push(f);
			ends.push(Reflect.field(values, f));
		}
	}

	public static function tween(object:Dynamic, values:Dynamic, duration:Float = 1, ?options:TweenOptions):FlxTween
	{
		var t = new FlxTween(object, values, duration, options);
		list.push(t);
		return t;
	}

	public function cancel():Void
	{
		active = false;
		finished = true;
		list.remove(this);
	}

	function step(dt:Float):Void
	{
		if (delayLeft > 0)
		{
			delayLeft -= dt;
			if (delayLeft > 0) return;
			dt = -delayLeft;
			delayLeft = 0;
		}
		if (!started)
		{
			started = true;
			for (f in fields) starts.push(Reflect.getProperty(object, f));
		}
		time += dt;
		percent = duration <= 0 ? 1 : Math.min(time / duration, 1);
		var e = ease(percent);
		for (i in 0...fields.length) Reflect.setProperty(object, fields[i], starts[i] + (ends[i] - starts[i]) * e);
		if (onUpdate != null) onUpdate(this);
		if (percent >= 1)
		{
			finished = true;
			active = false;
			if (onComplete != null) onComplete(this);
		}
	}

	public static function updateAll(dt:Float):Void
	{
		for (t in list.copy()) if (t.active) t.step(dt);
		list = list.filter(function(t) return !t.finished);
	}

	public static function clear():Void
	{
		for (t in list) t.active = false;
		list = [];
	}
}
