
package funkin.game;

using StringTools;

import funkin.backend.Paths;
import polymod.backends.PolymodAssets;

class KeyLayout
{
	public var keyCount(default, null):Int;
	public var lanes(default, null):Array<String>;

	public function new(keyCount:Int, lanes:Array<String>)
	{
		this.keyCount = keyCount;
		this.lanes = lanes;
	}

	public static function fromText(text:String, keyCount:Int):KeyLayout
	{
		if (keyCount < 1 || keyCount > 9)
			throw 'Invalid key count: ' + keyCount + '. Supported range is 1-9.';

		var lines:Array<String> = text.split("\n");
		var layoutLines:Array<String> = [];

		for (line in lines)
		{
			line = line.trim();

			if (line.length == 0 || line.startsWith("#"))
				continue;

			layoutLines.push(line);
		}

		if (layoutLines.length < keyCount)
			throw 'Key layout does not contain a definition for ' + keyCount + 'K.';

		var selectedLayout:String = layoutLines[keyCount - 1];

		var whitespace:EReg = new EReg("\\s+", "g");
		selectedLayout = whitespace.replace(selectedLayout, " ").trim();

		var lanes:Array<String> = selectedLayout.split(" ");

		if (lanes.length != keyCount)
			throw 'Invalid ' + keyCount + 'K layout: expected ' + keyCount
				+ ' lanes, got ' + lanes.length + '.';

		return new KeyLayout(keyCount, lanes);
	}

	public static function load(keyCount:Int):KeyLayout
	{
		var path:String = Paths.data('config/maniaLayouts.txt');

		if (!Paths.exists(path))
			throw 'Key layout file not found: ' + path;

		var text:String = PolymodAssets.getText(path);

		if (text == null)
			throw 'Failed to read key layout file: ' + path;

		return fromText(text, keyCount);
	}

	public function getLaneName(lane:Int):String
	{
		if (!hasLane(lane))
			throw 'Invalid lane index: ' + lane;

		return lanes[lane];
	}

	public function hasLane(lane:Int):Bool
	{
		return lane >= 0 && lane < keyCount;
	}
}
