import haxe.io.Bytes;
import cpp.Pointer;

@:cppFileCode('
extern "C" {
int ps4_init();
int ps4_width();
int ps4_height();
void ps4_clear(unsigned int rgb);
void ps4_rect(int x, int y, int w, int h, unsigned int rgb);
void ps4_blit(const unsigned char *rgba, int w, int h, int dx, int dy);
void ps4_present();
void ps4_pad_poll();
unsigned int ps4_pad_buttons();
int ps4_pad_axis(int i);
int ps4_audio_play(const char *path, int loop);
void ps4_audio_stop();
int ps4_audio_position_ms();
int ps4_image_load(const char *path);
int ps4_image_width(int id);
int ps4_image_height(int id);
void ps4_rect_alpha(int x, int y, int w, int h, unsigned int rgb, int alpha);
void ps4_image_free(int id);
void ps4_image_draw(int id, int sx, int sy, int sw, int sh, double dx, double dy, double dw, double dh, int alpha, int flipX);
}
')
class Ps4
{
	public static inline var L3 = 0x2;
	public static inline var R3 = 0x4;
	public static inline var OPTIONS = 0x8;
	public static inline var UP = 0x10;
	public static inline var RIGHT = 0x20;
	public static inline var DOWN = 0x40;
	public static inline var LEFT = 0x80;
	public static inline var L2 = 0x100;
	public static inline var R2 = 0x200;
	public static inline var L1 = 0x400;
	public static inline var R1 = 0x800;
	public static inline var TRIANGLE = 0x1000;
	public static inline var CIRCLE = 0x2000;
	public static inline var CROSS = 0x4000;
	public static inline var SQUARE = 0x8000;

	public static function init():Int return untyped __cpp__("ps4_init()");
	public static function width():Int return untyped __cpp__("ps4_width()");
	public static function height():Int return untyped __cpp__("ps4_height()");
	public static function clear(rgb:Int):Void untyped __cpp__("ps4_clear({0})", rgb);
	public static function rect(x:Int, y:Int, w:Int, h:Int, rgb:Int):Void untyped __cpp__("ps4_rect({0}, {1}, {2}, {3}, {4})", x, y, w, h, rgb);
	public static function present():Void untyped __cpp__("ps4_present()");
	public static function padPoll():Void untyped __cpp__("ps4_pad_poll()");
	public static function buttons():Int return untyped __cpp__("(int)ps4_pad_buttons()");
	public static function axis(i:Int):Int return untyped __cpp__("ps4_pad_axis({0})", i);
	public static function audioPlay(path:String, loop:Bool):Int return untyped __cpp__("ps4_audio_play({0}.utf8_str(), {1} ? 1 : 0)", path, loop);
	public static function audioStop():Void untyped __cpp__("ps4_audio_stop()");
	public static function audioPositionMs():Int return untyped __cpp__("ps4_audio_position_ms()");

	public static function imageLoad(path:String):Int return untyped __cpp__("ps4_image_load({0}.utf8_str())", path);
	public static function imageWidth(id:Int):Int return untyped __cpp__("ps4_image_width({0})", id);
	public static function imageHeight(id:Int):Int return untyped __cpp__("ps4_image_height({0})", id);
	public static function rectAlpha(x:Int, y:Int, w:Int, h:Int, rgb:Int, alpha:Int):Void untyped __cpp__("ps4_rect_alpha({0}, {1}, {2}, {3}, {4}, {5})", x, y, w, h, rgb, alpha);
	public static function imageFree(id:Int):Void untyped __cpp__("ps4_image_free({0})", id);
	public static function imageDraw(id:Int, sx:Int, sy:Int, sw:Int, sh:Int, dx:Float, dy:Float, dw:Float, dh:Float, alpha:Int, flipX:Bool):Void untyped __cpp__("ps4_image_draw({0}, {1}, {2}, {3}, {4}, {5}, {6}, {7}, {8}, {9}, {10} ? 1 : 0)", id, sx, sy, sw, sh, dx, dy, dw, dh, alpha, flipX);

	public static function blit(rgba:Bytes, w:Int, h:Int, x:Int, y:Int):Void
	{
		var p = Pointer.ofArray(rgba.getData());
		untyped __cpp__("ps4_blit((const unsigned char *){0}, {1}, {2}, {3}, {4})", p.raw, w, h, x, y);
	}
}
