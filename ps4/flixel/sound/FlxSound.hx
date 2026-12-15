package flixel.sound;

class FlxSound
{
	public var path:String;
	public var looped:Bool = false;
	public var playing(default, null):Bool = false;
	public var time(get, never):Float;

	public function new() {}

	function get_time():Float
	{
		return playing ? Ps4.audioPositionMs() : 0;
	}

	public function loadStream(path:String, looped:Bool = false):FlxSound
	{
		this.path = path;
		this.looped = looped;
		return this;
	}

	public function play():FlxSound
	{
		if (path != null && Ps4.audioPlay(path, looped) == 0) playing = true;
		return this;
	}

	public function stop():Void
	{
		if (playing) Ps4.audioStop();
		playing = false;
	}

	public function destroy():Void
	{
		stop();
	}
}
