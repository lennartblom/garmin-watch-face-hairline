import Toybox.Lang;

// Colours of Hairline White. themes/black has the same file for Hairline;
// the build picks one. All inside the MIP palette.
// The AMOLED always-on face stays black in both (see FaceView.setPalette).
module Theme {
    const BG = 0xFFFFFF;    // background
    const FG = 0x000000;    // hands, hour ticks, numerals, icons
    const DIM = 0x555555;   // text, arc tracks
    const TRACK = 0xAAAAAA; // minute ticks, battery outline, soft hands

    // Accent to draw for the one the user picked: most are too light for a
    // white background. The face's own six have a darker partner; any other
    // colour the watch offers goes down in palette steps until it stands out.
    function accent(color as Number) as Number {
        switch (color) {
            case 0xFF5500: return 0xFF5500; // orange
            case 0xFF0000: return 0xFF0000; // red
            case 0xFFAA00: return 0xAA5500; // amber
            case 0x55FF00: return 0x00AA00; // green
            case 0x00AAFF: return 0x0055FF; // blue
            case 0xAA55FF: return 0xAA00FF; // violet
        }
        var r = (color >> 16) & 0xFF;
        var g = (color >> 8) & 0xFF;
        var b = color & 0xFF;
        while (3 * r + 6 * g + b > 1400) {
            r = r > 0x55 ? r - 0x55 : 0;
            g = g > 0x55 ? g - 0x55 : 0;
            b = b > 0x55 ? b - 0x55 : 0;
        }
        return (r << 16) | (g << 8) | b;
    }
}
