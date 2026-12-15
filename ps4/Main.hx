class Main
{
	static function main()
	{
		var status = Ps4.init();
		Sys.println("ps4 init: " + status);
		var x = 960.0;
		var y = 540.0;
		var color = 0xFF3355;
		while (true)
		{
			Ps4.padPoll();
			var b = Ps4.buttons();
			var lx = (Ps4.axis(0) - 128) / 128;
			var ly = (Ps4.axis(1) - 128) / 128;
			if (Math.abs(lx) > 0.1) x += lx * 12;
			if (Math.abs(ly) > 0.1) y += ly * 12;
			if ((b & Ps4.LEFT) != 0) x -= 12;
			if ((b & Ps4.RIGHT) != 0) x += 12;
			if ((b & Ps4.UP) != 0) y -= 12;
			if ((b & Ps4.DOWN) != 0) y += 12;
			if ((b & Ps4.CROSS) != 0) color = 0x33FF55;
			if ((b & Ps4.CIRCLE) != 0) color = 0xFF3355;
			if ((b & Ps4.SQUARE) != 0) color = 0xFF55FF;
			if ((b & Ps4.TRIANGLE) != 0) color = 0x33CCFF;
			Ps4.clear(0x101018);
			Ps4.rect(Std.int(x) - 50, Std.int(y) - 50, 100, 100, color);
			Ps4.present();
		}
	}
}
