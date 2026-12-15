package flixel.animation;

class FlxAnimation
{
	public var name:String;
	public var frames:Array<String>;
	public var fps:Float;
	public var looped:Bool;

	public function new(name:String, frames:Array<String>, fps:Float, looped:Bool)
	{
		this.name = name;
		this.frames = frames;
		this.fps = fps;
		this.looped = looped;
	}
}
