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
		var pos = 0;
		while (true)
		{
			var s = text.indexOf("<SubTexture", pos);
			if (s < 0) break;
			var e = text.indexOf(">", s);
			if (e < 0) break;
			pos = e + 1;
			var a = attrs(text.substring(s + 11, e));
			var name = a.get("name");
			if (name == null) continue;
			var w = num(a, "width", 0);
			var h = num(a, "height", 0);
			frames.set(name, new Frame(num(a, "x", 0), num(a, "y", 0), w, h, num(a, "frameX", 0), num(a, "frameY", 0), num(a, "frameWidth", w), num(a, "frameHeight", h)));
		}
	}

	static function attrs(tag:String):Map<String, String>
	{
		var m = new Map<String, String>();
		var i = 0;
		while (i < tag.length)
		{
			var eq = tag.indexOf("=", i);
			if (eq < 0) break;
			var key = StringTools.trim(tag.substring(i, eq));
			var q = tag.charAt(eq + 1);
			if (q != "\"" && q != "'")
			{
				i = eq + 1;
				continue;
			}
			var end = tag.indexOf(q, eq + 2);
			if (end < 0) break;
			m.set(key, unescape(tag.substring(eq + 2, end)));
			i = end + 1;
		}
		return m;
	}

	static function unescape(s:String):String
	{
		if (s.indexOf("&") < 0) return s;
		s = StringTools.replace(s, "&quot;", "\"");
		s = StringTools.replace(s, "&apos;", "'");
		s = StringTools.replace(s, "&lt;", "<");
		s = StringTools.replace(s, "&gt;", ">");
		return StringTools.replace(s, "&amp;", "&");
	}

	static function num(a:Map<String, String>, key:String, def:Int):Int
	{
		var v = a.get(key);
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
