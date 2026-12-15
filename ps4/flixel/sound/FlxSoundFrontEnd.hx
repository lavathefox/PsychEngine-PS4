package flixel.sound;

class FlxSoundFrontEnd
{
	public var music:FlxSound;

	public function new() {}

	public function playMusic(path:String, looped:Bool = true):FlxSound
	{
		if (music != null) music.destroy();
		music = new FlxSound().loadStream(path, looped);
		return music.play();
	}
}
