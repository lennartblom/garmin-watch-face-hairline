import Toybox.Lang;

// Colours of Hairline (black). themes/white has the same file for Hairline
// White; the build picks one. All inside the MIP palette.
module Theme {
    const BG = 0x000000;    // background
    const FG = 0xFFFFFF;    // hands, hour ticks, numerals, icons
    const DIM = 0xAAAAAA;   // text, arc tracks
    const TRACK = 0x555555; // minute ticks, battery outline, soft hands

    // Accent to draw for the one the user picked.
    function accent(color as Number) as Number {
        return color;
    }
}
