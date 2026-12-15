package flixel.group;

class FlxTypedGroup<T:FlxBasic> extends FlxBasic
{
	public var members(default, null):Array<T> = [];
	public var length(get, never):Int;

	public function new() { super(); }

	function get_length():Int
	{
		return members.length;
	}

	public function add(object:T):T
	{
		if (object != null && members.indexOf(object) < 0) members.push(object);
		return object;
	}

	public function insert(position:Int, object:T):T
	{
		if (object != null && members.indexOf(object) < 0) members.insert(position, object);
		return object;
	}

	public function remove(object:T, splice:Bool = false):T
	{
		members.remove(object);
		return object;
	}

	public function clear():Void
	{
		members = [];
	}

	public function iterator():Iterator<T>
	{
		return members.iterator();
	}

	override public function update(elapsed:Float):Void
	{
		var i = 0;
		while (i < members.length)
		{
			var m = members[i++];
			if (m != null && m.exists && m.active) m.update(elapsed);
		}
	}

	override public function draw():Void
	{
		var i = 0;
		while (i < members.length)
		{
			var m = members[i++];
			if (m != null && m.exists && m.visible) m.draw();
		}
	}

	override public function destroy():Void
	{
		for (m in members) if (m != null) m.destroy();
		members = [];
		super.destroy();
	}
}

typedef FlxGroup = FlxTypedGroup<FlxBasic>;
