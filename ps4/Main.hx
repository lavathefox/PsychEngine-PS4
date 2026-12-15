import flixel.FlxG;
import flixel.FlxGame;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;

class DemoState extends FlxState
{
	var box:FlxSprite;
	var speed:Float = 480;

	override public function create():Void
	{
		FlxG.camera.bgColor = 0xFF101018;
		box = new FlxSprite(590, 310).makeGraphic(100, 100, 0xFFFF3355);
		add(box);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var p = FlxG.pad;
		var dx = p.axis(0);
		var dy = p.axis(1);
		if (p.pressed(Ps4.LEFT)) dx -= 1;
		if (p.pressed(Ps4.RIGHT)) dx += 1;
		if (p.pressed(Ps4.UP)) dy -= 1;
		if (p.pressed(Ps4.DOWN)) dy += 1;
		box.x += dx * speed * elapsed;
		box.y += dy * speed * elapsed;
		if (p.pressed(Ps4.CROSS)) box.color = 0x33FF55;
		if (p.pressed(Ps4.CIRCLE)) box.color = 0xFF3355;
		if (p.pressed(Ps4.SQUARE)) box.color = 0xFF55FF;
		if (p.pressed(Ps4.TRIANGLE)) box.color = 0x33CCFF;
		if (p.justPressed(Ps4.R1))
			FlxTween.tween(box.scale, {x: 1.5, y: 1.5}, 0.3, {ease: FlxEase.quadOut, onComplete: function(_) FlxTween.tween(box.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.quadIn})});
		if (p.justPressed(Ps4.L1))
			FlxTween.tween(FlxG.camera, {zoom: 1.2}, 0.3, {ease: FlxEase.sineOut, onComplete: function(_) FlxTween.tween(FlxG.camera, {zoom: 1}, 0.3, {ease: FlxEase.sineIn})});
		if (p.justPressed(Ps4.OPTIONS)) FlxG.resetState();
	}
}

class Main
{
	static function main()
	{
		new FlxGame(1280, 720, DemoState).run();
	}
}
