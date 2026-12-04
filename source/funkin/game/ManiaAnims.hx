
package funkin.game;

import funkin.backend.Paths;
import polymod.backends.PolymodAssets;

using StringTools;

class ManiaAnims
{
    public static inline var PATH:String = 'data/config/maniaAnims.txt';

    /**
     * Loads the character animation mappings for a key count.
     *
     * Each line represents a key count, starting at 1K.
     * Each whitespace-separated entry represents a lane.
     */
    public static function load(keyCount:Int):Array<String>
    {
        if (keyCount < 1 || keyCount > 9)
            throw 'Invalid mania key count: $keyCount';

        var path:String = Paths.data('config/maniaAnims.txt');

        if (!Paths.exists(path))
            throw 'Missing mania animation configuration: $path';

        return fromText(PolymodAssets.getText(path), keyCount);
    }

    /**
     * Parses the configuration text.
     */
    public static function fromText(text:String, keyCount:Int):Array<String>
    {
        if (keyCount < 1 || keyCount > 9)
            throw 'Invalid mania key count: $keyCount';

        var lines:Array<String> = [];

        for (line in text.split('\n'))
        {
            line = line.trim();

            if (line.length == 0 || line.startsWith('#'))
                continue;

            lines.push(line);
        }

        if (keyCount > lines.length)
            throw 'No mania animation configuration exists for $keyCount keys';

        // Split on any whitespace, not just spaces.
        var animations:Array<String> = lines[keyCount - 1].split(' ');

        animations = [
            for (animation in animations)
                if (animation.trim().length > 0)
                    animation.trim()
        ];

        if (animations.length != keyCount)
        {
            throw 'Mania animation configuration for $keyCount keys has '
                + animations.length + ' entries instead of $keyCount';
        }

        for (animation in animations)
        {
            if (!animation.startsWith('sing'))
                throw 'Invalid mania character animation: $animation';

            var direction:String = animation.substr(4).toUpperCase();

            if (PlayState.NOTE_DIRECTIONS.indexOf(direction) == -1)
                throw 'Unsupported mania animation direction: $animation';
        }

        return animations;
    }
}
