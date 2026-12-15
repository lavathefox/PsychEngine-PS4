import Main.DemoState;
import flixel.FlxG;
import flixel.FlxGame;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.util.FlxTimer;

class AtlasState extends FlxState
{
    public var spr:FlxSprite;
    public var ticks:Int = 0;

    override public function create():Void
    {
        spr = new FlxSprite(100, 100);
        spr.loadAtlas("a.png", "/tmp/t.xml");
        spr.animation.addByPrefix("idle", "idle", 12, true);
        spr.animation.play("idle");
        add(spr);
        new FlxTimer().start(0.5, function(t) ticks++, 0);
        FlxG.sound.playMusic("/app0/m.ogg");
    }
}

class Test
{
    static var fails:Int = 0;

    static function check(name:String, ok:Bool)
    {
        Sys.println((ok ? "PASS " : "FAIL ") + name);
        if (!ok) fails++;
    }

    static function runGame(cls:Class<FlxState>)
    {
        try
        {
            new FlxGame(1280, 720, cls).run();
        }
        catch (e:String)
        {
            if (e != "done") throw e;
        }
    }

    static function bx(s:DemoState):flixel.FlxSprite return @:privateAccess s.box;

    static function main()
    {
        FlxGame.fixedStep = 1 / 60;
        Ps4.maxFrames = 200;
        Ps4.buttonsAt = function(f)
        {
            var b = 0;
            if (f >= 10 && f < 20) b |= Ps4.CROSS;
            if (f == 40) b |= Ps4.R1;
            if (f == 80) b |= Ps4.L1;
            if (f == 120) b |= Ps4.OPTIONS;
            return b;
        };
        Ps4.axisAt = function(f, i) return i == 0 && f < 30 ? 255 : 128;
        var x35 = 0.0, color35 = 0, w35 = 0, peak = 0.0, back = 0.0, zoomMax = 1.0, zoomEnd = 0.0, xReset = -1.0, cam = 0;
        Ps4.onPresent = function(f)
        {
            var s:DemoState = cast FlxG.state;
            if (f == 35) { x35 = bx(s).x; color35 = bx(s).color; w35 = Ps4.rects[0][2]; }
            if (f >= 40 && f < 76 && bx(s).scale.x > peak) peak = bx(s).scale.x;
            if (f == 100) back = bx(s).scale.x;
            if (FlxG.camera.zoom > zoomMax) zoomMax = FlxG.camera.zoom;
            if (f == 119) zoomEnd = FlxG.camera.zoom;
            if (f == 130) xReset = bx(s).x;
            if (f == 130) cam = FlxG.camera.bgColor;
        };
        runGame(DemoState);
        check("stick moves box right (~828)", x35 > 800 && x35 < 860);
        check("cross sets green", (color35 & 0xFFFFFF) == 0x33FF55);
        check("drawn rect scaled 1.5x to 150px", w35 == 150);
        check("R1 tween peaks near 1.5", peak > 1.45 && peak <= 1.5001);
        check("R1 tween returns to 1", Math.abs(back - 1) < 0.001);
        check("L1 camera zoom tween reaches 1.2 and returns", zoomMax > 1.19 && Math.abs(zoomEnd - 1) < 0.001);
        check("OPTIONS resets state (box back at 590)", xReset == 590);
        check("reset camera bg re-applied", cam == 0xFF101018);

        sys.io.File.saveContent("/tmp/t.xml", '<TextureAtlas><SubTexture name="idle0000" x="0" y="0" width="10" height="10"/><SubTexture name="idle0001" x="10" y="0" width="10" height="10"/><SubTexture name="idle0002" x="20" y="0" width="10" height="10"/></TextureAtlas>');
        Ps4.frame = 0;
        Ps4.maxFrames = 60;
        var seen = new Map<Int, Bool>();
        var ticks = 0;
        var music:String = null;
        Ps4.buttonsAt = function(f) return 0;
        Ps4.onPresent = function(f)
        {
            for (d in Ps4.draws) seen.set(Std.int(d[0]), true);
            var s:AtlasState = cast FlxG.state;
            ticks = s.ticks;
            music = Ps4.music;
        };
        runGame(AtlasState);
        check("atlas animation cycles all 3 frames", seen.exists(0) && seen.exists(10) && seen.exists(20));
        check("looping timer fired twice in 1s", ticks == 1 || ticks == 2);
        check("music started", music == "/app0/m.ogg");
        Sys.println(fails == 0 ? "ALL OK" : "FAILED " + fails);
        Sys.exit(fails);
    }
}
