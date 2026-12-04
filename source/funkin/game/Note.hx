
package funkin.game;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.math.FlxRect;
import funkin.chart.Conductor;
import funkin.backend.Paths;

using StringTools;

class Note extends FlxSprite
{
	public var strumTime:Float = 0;

	public var mustPress:Bool = false;
	public var noteData:Int = 0;
	public var canBeHit:Bool = false;
	public var tooLate:Bool = false;
	public var wasGoodHit:Bool = false;
	public var prevNote:Note;

	public var sustainLength:Float = 0;
	public var isSustainNote:Bool = false;

	public var noteScore:Float = 1;

	public var laneName(default, null):String;

	public static var swagWidth:Float = 160 * 0.7;
	public static var PURP_NOTE:Int = 0;
	public static var GREEN_NOTE:Int = 2;
	public static var BLUE_NOTE:Int = 1;
	public static var RED_NOTE:Int = 3;

	public function new(strumTime:Float, noteData:Int, ?prevNote:Note, ?sustainNote:Bool = false)
	{
		super();

		if (noteData < 0 || noteData >= PlayState.keyCount)
			throw 'Invalid note lane: $noteData';

		laneName = PlayState.keyLayout.getLaneName(noteData);

		if (prevNote == null)
			prevNote = this;

		this.prevNote = prevNote;
		isSustainNote = sustainNote;

		y -= 2000;
		this.strumTime = strumTime;
		this.noteData = noteData;

		applyNoteVisuals();
	}

	// Normal atlas lane prefix.
	private function getNotePrefix():String
	{
		if (laneName == null || laneName.length == 0)
			throw 'Invalid note lane name';

		return laneName;
	}

	// Original four-lane pixel graphics mapping.
	private function getPixelNotePrefix():String
	{
		return switch (laneName)
		{
			case 'left': 'purple';
			case 'down': 'blue';
			case 'up': 'green';
			case 'right': 'red';
			default: throw 'Unsupported pixel note lane: $laneName';
		};
	}

	private function getScrollAnimation():String
	{
		return (PlayState.isPixelStage ? getPixelNotePrefix() : getNotePrefix()) + 'Scroll';
	}

	private function getHoldEndAnimation():String
	{
		return (PlayState.isPixelStage ? getPixelNotePrefix() : getNotePrefix()) + 'holdend';
	}

	private function getHoldAnimation():String
	{
		return (PlayState.isPixelStage ? getPixelNotePrefix() : getNotePrefix()) + 'hold';
	}

	private function applyNoteVisuals():Void
	{
		// Important for pooled notes: remove animations from the previous use.
		animation.destroyAnimations();

		if (PlayState.isPixelStage)
		{
			// Pixel graphics only support the original four directions.
			if (laneName != 'left' && laneName != 'down'
				&& laneName != 'up' && laneName != 'right')
			{
				throw 'Pixel stages do not support the "$laneName" lane yet';
			}

			var pixelPrefix:String = getPixelNotePrefix();

			if (isSustainNote)
			{
				loadGraphic(Paths.graphic(Paths.image('weeb/pixelUI/arrowEnds')), true, 7, 6);

				animation.add('purpleholdend', [4]);
				animation.add('greenholdend', [6]);
				animation.add('redholdend', [7]);
				animation.add('blueholdend', [5]);

				animation.add('purplehold', [0]);
				animation.add('greenhold', [2]);
				animation.add('redhold', [3]);
				animation.add('bluehold', [1]);
			}
			else
			{
				loadGraphic(Paths.graphic(Paths.image('weeb/pixelUI/arrows-pixels')), true, 17, 17);

				animation.add('greenScroll', [6]);
				animation.add('redScroll', [7]);
				animation.add('blueScroll', [5]);
				animation.add('purpleScroll', [4]);
			}

			setGraphicSize(Std.int(width * PlayState.daPixelZoom * PlayState.getManiaScale()));
			updateHitbox();
		}
		else
		{
			frames = Paths.sparrow('gameplay/NOTE_assets');

			var prefix:String = getNotePrefix();

			if (isSustainNote)
			{
				animation.addByPrefix(prefix + 'holdend', prefix + ' hold end');
				animation.addByPrefix(prefix + 'hold', prefix + ' hold');
			}
			else
			{
				animation.addByPrefix(prefix + 'Scroll', prefix + '0');
			}

			setGraphicSize(Std.int(width * 0.7 * PlayState.getManiaScale()));
			updateHitbox();
			antialiasing = true;
		}

		// Play the appropriate animation.
		if (!isSustainNote)
			animation.play(getScrollAnimation());

		if (isSustainNote && prevNote != null)
		{
			alpha = 0.6;

			animation.play(getHoldEndAnimation());

			updateHitbox();

			if (PlayState.isPixelStage)
				x += 30;

			if (prevNote.isSustainNote)
			{
				prevNote.animation.play(prevNote.getHoldAnimation());

				prevNote.offset.y = -19;
				prevNote.scale.y *= ((strumTime - prevNote.strumTime) / 100 * 0.75)
					* FlxMath.roundDecimal(PlayState.SONG.speed, 2);

				prevNote.updateHitbox();
			}
		}
	}

	public function resetNote(strumTime:Float, noteData:Int, ?prevNote:Note, ?sustainNote:Bool = false):Void
	{
		if (clipRect != null)
		{
			clipRect.put();
			clipRect = null;
		}

		if (noteData < 0 || noteData >= PlayState.keyCount)
			throw 'Invalid note lane: $noteData';

		laneName = PlayState.keyLayout.getLaneName(noteData);

		flipY = false;
		alpha = 1;
		canBeHit = false;
		tooLate = false;
		wasGoodHit = false;
		sustainLength = 0;
		noteScore = 1;

		scale.set(1, 1);
		offset.set(0, 0);

		if (prevNote == null)
			prevNote = this;

		this.prevNote = prevNote;
		isSustainNote = sustainNote;
		this.strumTime = strumTime;
		this.noteData = noteData;

		applyNoteVisuals();
	}

	public function updateSustainFlip(strumLineY:Float, upY:Float = 50, downY:Float = -1):Void
	{
		if (!isSustainNote)
			return;

		var scrollFactor:Float = getScrollFactor(strumLineY, upY, downY);

		if (animation.curAnim != null && animation.curAnim.name.endsWith('holdend'))
			flipY = scrollFactor >= 0.5;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		updateTiming();
	}

	// PlayState handles note timing in its single note pass.
	public function updateTiming():Void
	{
		if (mustPress)
		{
			if (strumTime > Conductor.songPosition - Conductor.safeZoneOffset
				&& strumTime < Conductor.songPosition + (Conductor.safeZoneOffset * 0.5))
			{
				canBeHit = true;
			}
			else
			{
				canBeHit = false;
			}

			if (strumTime < Conductor.songPosition - Conductor.safeZoneOffset)
				tooLate = true;
		}
		else
		{
			canBeHit = false;
		}

		if (tooLate && alpha > 0.3)
			alpha = 0.3;
	}

	@:noCompletion
	override function set_clipRect(rect:FlxRect):FlxRect
	{
		clipRect = rect;

		if (frames != null)
			frame = frames.frames[animation.frameIndex];

		return rect;
	}

	public function getScrollFactor(strumLineY:Float, upY:Float = 50, downY:Float = -1):Float
	{
		var resolvedDownY:Float = (downY < 0) ? (FlxG.height - 150) : downY;
		return FlxMath.bound((strumLineY - upY) / (resolvedDownY - upY), 0, 1);
	}

	public function clipToStrumLine(strumLineY:Float, upY:Float = 50, downY:Float = -1):Void
	{
		if (!isSustainNote || frame == null)
			return;

		var scrollFactor:Float = getScrollFactor(strumLineY, upY, downY);
		updateSustainFlip(strumLineY, upY, downY);

		var center:Float = strumLineY + width / 2;

		if (wasGoodHit || (prevNote.wasGoodHit && !canBeHit))
		{
			var upPassed:Bool = y + offset.y * scale.y <= center;
			var downPassed:Bool = y - offset.y * scale.y + height >= center;

			if (FlxMath.lerp(upPassed ? 1 : 0, downPassed ? 1 : 0, scrollFactor) > 0)
			{
				var swagRect:FlxRect = clipRect;

				if (swagRect == null)
					swagRect = new FlxRect(0, 0, frameWidth, frameHeight);

				var upClipY:Float = (center - y) / scale.y;
				var upClipHeight:Float = (height / scale.y) - upClipY;

				var downClipHeight:Float = (center - y) / scale.y;
				var downClipY:Float = frameHeight - downClipHeight;

				swagRect.width = FlxMath.lerp(width / scale.x, frameWidth, scrollFactor);
				swagRect.y = FlxMath.lerp(upClipY, downClipY, scrollFactor);
				swagRect.height = FlxMath.lerp(upClipHeight, downClipHeight, scrollFactor);

				clipRect = swagRect;
			}
		}
	}
}
