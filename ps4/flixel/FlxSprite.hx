package flixel;

import flixel.animation.FlxAnimationController;
import flixel.math.FlxPoint;

class FlxSprite extends FlxObject
{
	public var scale:FlxPoint = new FlxPoint(1, 1);
	public var offset:FlxPoint = new FlxPoint();
	public var alpha:Float = 1;
	public var color:Int = 0xFFFFFF;
	public var flipX:Bool = false;
	public var antialiasing:Bool = true;
	public var animation:FlxAnimationController;
	public var frameWidth(default, null):Int = 0;
	public var frameHeight(default, null):Int = 0;
	@:allow(flixel.animation.FlxAnimationController)
	var atlas:Atlas;
	var image:Int = -1;
	var solid:Bool = false;

	public function new(x:Float = 0, y:Float = 0, ?path:String)
	{
		super(x, y);
		animation = new FlxAnimationController(this);
		if (path != null) loadGraphic(path);
	}

	public function loadGraphic(path:String):FlxSprite
	{
		image = Ps4.imageLoad(path);
		atlas = null;
		solid = false;
		frameWidth = image < 0 ? 0 : Ps4.imageWidth(image);
		frameHeight = image < 0 ? 0 : Ps4.imageHeight(image);
		width = frameWidth;
		height = frameHeight;
		return this;
	}

	public function loadAtlas(png:String, xml:String):FlxSprite
	{
		atlas = new Atlas(png, xml);
		image = -1;
		solid = false;
		return this;
	}

	public function makeGraphic(w:Int, h:Int, col:Int = 0xFFFFFFFF):FlxSprite
	{
		solid = true;
		atlas = null;
		image = -1;
		color = col & 0xFFFFFF;
		alpha = ((col >>> 24) & 255) / 255;
		frameWidth = w;
		frameHeight = h;
		width = w;
		height = h;
		return this;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		animation.update(elapsed);
	}

	override public function draw():Void
	{
		if (!visible || alpha <= 0) return;
		var cam = FlxG.camera;
		var k = cam.scaleFactor;
		var sx = scale.x * k;
		var sy = scale.y * k;
		var a = Std.int(Math.min(alpha, 1) * 255);
		if (solid)
		{
			var dw = width * sx;
			var dh = height * sy;
			var cx = cam.toX(x - offset.x + width / 2, scrollFactor.x);
			var cy = cam.toY(y - offset.y + height / 2, scrollFactor.y);
			Ps4.rectAlpha(Math.round(cx - dw / 2), Math.round(cy - dh / 2), Math.round(dw), Math.round(dh), color & 0xFFFFFF, a);
		}
		else if (atlas != null)
		{
			var name = animation.frameName;
			if (name == null || atlas.image < 0) return;
			var f = atlas.frames.get(name);
			if (f == null) return;
			width = f.fw;
			height = f.fh;
			var cx = cam.toX(x - offset.x + width / 2, scrollFactor.x);
			var cy = cam.toY(y - offset.y + height / 2, scrollFactor.y);
			var left = cx - width * sx / 2;
			var top = cy - height * sy / 2;
			Ps4.imageDraw(atlas.image, f.x, f.y, f.w, f.h, left - f.fx * sx, top - f.fy * sy, f.w * sx, f.h * sy, a, flipX);
		}
		else if (image >= 0)
		{
			var dw = width * sx;
			var dh = height * sy;
			var cx = cam.toX(x - offset.x + width / 2, scrollFactor.x);
			var cy = cam.toY(y - offset.y + height / 2, scrollFactor.y);
			Ps4.imageDraw(image, 0, 0, frameWidth, frameHeight, cx - dw / 2, cy - dh / 2, dw, dh, a, flipX);
		}
	}

	override public function destroy():Void
	{
		if (image >= 0) Ps4.imageFree(image);
		if (atlas != null && atlas.image >= 0) Ps4.imageFree(atlas.image);
		image = -1;
		atlas = null;
		super.destroy();
	}
}
