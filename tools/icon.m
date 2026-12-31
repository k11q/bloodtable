// Writes the pictures of the app's icon into a folder that iconutil makes an .icns of. The drawing is the one for the Dock.
#include "../packages/macshell/mac/macshell.m"

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc != 2) return 2;
        for (int side = 16; side <= 512; side *= 2) for (int scale = 1; scale <= 2; scale++) {
            if (side == 64) continue;
            NSInteger px = side * scale;
            NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:px pixelsHigh:px bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
            NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
            NSAffineTransform *fit = [NSAffineTransform transform];
            [fit scaleBy:px / 1024.0];
            [fit concat];
            draw_icon([NSColor colorWithSRGBRed:0.09 green:0.09 blue:0.10 alpha:1]);
            NSString *name = [NSString stringWithFormat:@"%s/icon_%dx%d%s.png", argv[1], side, side, scale == 2 ? "@2x" : ""];
            if (![[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:name atomically:YES]) return 1;
        }
        return 0;
    }
}
