class Frame
{
	public var x:Int;
	public var y:Int;
	public var w:Int;
	public var h:Int;
	public var fx:Int;
	public var fy:Int;
	public var fw:Int;
	public var fh:Int;

	public function new(x:Int, y:Int, w:Int, h:Int, fx:Int, fy:Int, fw:Int, fh:Int)
	{
		this.x = x;
		this.y = y;
		this.w = w;
		this.h = h;
		this.fx = fx;
		this.fy = fy;
		this.fw = fw;
		this.fh = fh;
	}
}

class Atlas
{
	public var image:Int;
	public var frames:Map<String, Frame> = new Map();

	public function new(png:String, xml:String)
	{
		image = Ps4.imageLoad(png);
		var text = sys.io.File.getContent(xml);
		if (text.length > 0 && text.charCodeAt(0) == 0xFEFF) text = text.substr(1);
		var root = Xml.parse(text).firstElement();
		for (e in root.elementsNamed("SubTexture"))
		{
			var w = num(e, "width", 0);
			var h = num(e, "height", 0);
			frames.set(e.get("name"), new Frame(num(e, "x", 0), num(e, "y", 0), w, h, num(e, "frameX", 0), num(e, "frameY", 0), num(e, "frameWidth", w), num(e, "frameHeight", h)));
		}
	}

	static function num(e:Xml, key:String, def:Int):Int
	{
		var v = e.get(key);
		if (v == null) return def;
		var n = Std.parseInt(v);
		return n == null ? def : n;
	}

	public function has(name:String):Bool
	{
		return frames.exists(name);
	}

	public function draw(name:String, x:Float, y:Float, scale:Float = 1, alpha:Int = 255, flipX:Bool = false):Bool
	{
		var f = frames.get(name);
		if (f == null || image < 0) return false;
		Ps4.imageDraw(image, f.x, f.y, f.w, f.h, x - f.fx * scale, y - f.fy * scale, f.w * scale, f.h * scale, alpha, flipX);
		return true;
	}

	public function drawCenter(name:String, cx:Float, cy:Float, scale:Float = 1, alpha:Int = 255, flipX:Bool = false):Bool
	{
		var f = frames.get(name);
		if (f == null) return false;
		return draw(name, cx - f.fw * scale / 2, cy - f.fh * scale / 2, scale, alpha, flipX);
	}
}
