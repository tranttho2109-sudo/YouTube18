#import "YT18UIHelpers.h"
#import "YT18Model.h"
#import <math.h>

static BOOL YT18IsDark(void) {
    return [YT18Config sharedConfig].darkModeEnabled;
}

UIColor *YT18BgColor(void) {
    return YT18IsDark()
        ? [UIColor colorWithRed:0.06f green:0.06f blue:0.06f alpha:1.0f]
        : [UIColor colorWithRed:1.00f green:1.00f blue:1.00f alpha:1.0f];
}

UIColor *YT18SurfaceColor(void) {
    return YT18IsDark()
        ? [UIColor colorWithRed:0.11f green:0.11f blue:0.11f alpha:1.0f]
        : [UIColor colorWithRed:0.96f green:0.96f blue:0.96f alpha:1.0f];
}

UIColor *YT18ChipBgColor(void) {
    return YT18IsDark()
        ? [UIColor colorWithRed:0.15f green:0.15f blue:0.15f alpha:1.0f]
        : [UIColor colorWithRed:0.93f green:0.93f blue:0.93f alpha:1.0f];
}

UIColor *YT18ChipSelectedBgColor(void) {
    return YT18IsDark()
        ? [UIColor colorWithRed:0.95f green:0.95f blue:0.95f alpha:1.0f]
        : [UIColor colorWithRed:0.06f green:0.06f blue:0.06f alpha:1.0f];
}

UIColor *YT18ChipSelectedTextColor(void) {
    return YT18IsDark()
        ? [UIColor colorWithRed:0.06f green:0.06f blue:0.06f alpha:1.0f]
        : [UIColor colorWithRed:1.00f green:1.00f blue:1.00f alpha:1.0f];
}

UIColor *YT18TextPrimaryColor(void) {
    return YT18IsDark()
        ? [UIColor colorWithWhite:0.96f alpha:1.0f]
        : [UIColor colorWithWhite:0.07f alpha:1.0f];
}

UIColor *YT18TextSecondaryColor(void) {
    return YT18IsDark()
        ? [UIColor colorWithWhite:0.65f alpha:1.0f]
        : [UIColor colorWithWhite:0.40f alpha:1.0f];
}

UIColor *YT18SeparatorColor(void) {
    return YT18IsDark()
        ? [UIColor colorWithWhite:1.0f alpha:0.11f]
        : [UIColor colorWithWhite:0.0f alpha:0.10f];
}

UIColor *YT18RedColor(void) {
    return [UIColor colorWithRed:1.00f green:0.00f blue:0.20f alpha:1.0f];
}

UIImage *YT18LogoBadgeImage(CGFloat height) {
    CGFloat w = roundf(height * 1.42f);
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(w, height), NO, [UIScreen mainScreen].scale);
    UIBezierPath *bg = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0.0f, 0.0f, w, height)
                                                  cornerRadius:height * 0.27f];
    [YT18RedColor() setFill];
    [bg fill];

    CGFloat th = height * 0.44f;
    CGFloat tw = th * 0.86f;
    CGFloat tx = (w - tw) * 0.5f + height * 0.05f;
    CGFloat cy = height * 0.5f;
    UIBezierPath *tri = [UIBezierPath bezierPath];
    [tri moveToPoint:CGPointMake(tx, cy - th * 0.5f)];
    [tri addLineToPoint:CGPointMake(tx, cy + th * 0.5f)];
    [tri addLineToPoint:CGPointMake(tx + tw, cy)];
    [tri closePath];
    [[UIColor whiteColor] setFill];
    [tri fill];

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

UIImage *YT18DrawIcon(YT18IconType icon, CGFloat size, UIColor *color, BOOL filled) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(size, size), NO, [UIScreen mainScreen].scale);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextScaleCTM(ctx, size / 24.0f, size / 24.0f);
    UIColor *ink = color ? color : [UIColor whiteColor];
    [ink setStroke];
    [ink setFill];
    CGContextSetLineWidth(ctx, 1.9f);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextSetLineJoin(ctx, kCGLineJoinRound);

    switch (icon) {
        case YT18IconHome: {
            CGContextBeginPath(ctx);
            CGContextMoveToPoint(ctx, 4.0f, 10.2f);
            CGContextAddLineToPoint(ctx, 12.0f, 3.6f);
            CGContextAddLineToPoint(ctx, 20.0f, 10.2f);
            CGContextAddLineToPoint(ctx, 20.0f, 20.0f);
            CGContextAddLineToPoint(ctx, 14.5f, 20.0f);
            CGContextAddLineToPoint(ctx, 14.5f, 14.2f);
            CGContextAddLineToPoint(ctx, 9.5f, 14.2f);
            CGContextAddLineToPoint(ctx, 9.5f, 20.0f);
            CGContextAddLineToPoint(ctx, 4.0f, 20.0f);
            CGContextClosePath(ctx);
            if (filled) CGContextFillPath(ctx);
            else CGContextStrokePath(ctx);
            break;
        }
        case YT18IconSearch: {
            CGContextSetLineWidth(ctx, filled ? 2.4f : 1.9f);
            CGContextStrokeEllipseInRect(ctx, CGRectMake(3.6f, 3.6f, 12.8f, 12.8f));
            CGContextMoveToPoint(ctx, 14.8f, 14.8f);
            CGContextAddLineToPoint(ctx, 20.4f, 20.4f);
            CGContextStrokePath(ctx);
            break;
        }
        case YT18IconLibrary: {
            UIBezierPath *back = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(5.5f, 3.5f, 15.0f, 13.5f) cornerRadius:2.2f];
            if (filled) {
                [back fill];
            } else {
                back.lineWidth = 1.8f;
                [back stroke];
            }
            CGContextMoveToPoint(ctx, 3.2f, 7.5f);
            CGContextAddLineToPoint(ctx, 3.2f, 19.6f);
            CGContextAddLineToPoint(ctx, 16.5f, 19.6f);
            CGContextStrokePath(ctx);
            if (filled) {
                UIColor *cut = YT18BgColor();
                [cut setFill];
                CGContextBeginPath(ctx);
                CGContextMoveToPoint(ctx, 11.2f, 7.4f);
                CGContextAddLineToPoint(ctx, 11.2f, 13.1f);
                CGContextAddLineToPoint(ctx, 16.0f, 10.25f);
                CGContextClosePath(ctx);
                CGContextFillPath(ctx);
            } else {
                CGContextBeginPath(ctx);
                CGContextMoveToPoint(ctx, 11.2f, 7.4f);
                CGContextAddLineToPoint(ctx, 11.2f, 13.1f);
                CGContextAddLineToPoint(ctx, 16.0f, 10.25f);
                CGContextClosePath(ctx);
                CGContextFillPath(ctx);
            }
            break;
        }
        case YT18IconSettings: {
            CGContextSetLineWidth(ctx, filled ? 2.2f : 1.8f);
            CGContextStrokeEllipseInRect(ctx, CGRectMake(8.2f, 8.2f, 7.6f, 7.6f));
            for (int i = 0; i < 8; i++) {
                CGFloat a = (CGFloat)i * (CGFloat)(M_PI / 4.0);
                CGContextMoveToPoint(ctx, 12.0f + cosf(a) * 6.8f, 12.0f + sinf(a) * 6.8f);
                CGContextAddLineToPoint(ctx, 12.0f + cosf(a) * 9.8f, 12.0f + sinf(a) * 9.8f);
            }
            CGContextStrokePath(ctx);
            break;
        }
        case YT18IconPlay: {
            CGContextBeginPath(ctx);
            CGContextMoveToPoint(ctx, 6.8f, 4.4f);
            CGContextAddLineToPoint(ctx, 6.8f, 19.6f);
            CGContextAddLineToPoint(ctx, 19.6f, 12.0f);
            CGContextClosePath(ctx);
            CGContextFillPath(ctx);
            break;
        }
        case YT18IconPause: {
            UIBezierPath *b1 = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(5.8f, 4.6f, 4.4f, 14.8f) cornerRadius:1.2f];
            UIBezierPath *b2 = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(13.8f, 4.6f, 4.4f, 14.8f) cornerRadius:1.2f];
            [b1 fill];
            [b2 fill];
            break;
        }
        case YT18IconRewind10: {
            CGContextSetLineWidth(ctx, 2.0f);
            CGContextAddArc(ctx, 12.0f, 12.5f, 7.6f, -1.55f, 3.65f, 0);
            CGContextStrokePath(ctx);
            CGContextMoveToPoint(ctx, 11.8f, 4.9f);
            CGContextAddLineToPoint(ctx, 8.2f, 3.1f);
            CGContextMoveToPoint(ctx, 11.8f, 4.9f);
            CGContextAddLineToPoint(ctx, 9.2f, 8.0f);
            CGContextStrokePath(ctx);
            [@"10" drawInRect:CGRectMake(5.5f, 8.4f, 13.0f, 9.0f)
                     withFont:[UIFont boldSystemFontOfSize:7.5f]
                lineBreakMode:NSLineBreakByClipping
                    alignment:NSTextAlignmentCenter];
            break;
        }
        case YT18IconForward10: {
            CGContextSetLineWidth(ctx, 2.0f);
            CGContextAddArc(ctx, 12.0f, 12.5f, 7.6f, -1.55f, -0.50f, 1);
            CGContextStrokePath(ctx);
            CGContextMoveToPoint(ctx, 12.2f, 4.9f);
            CGContextAddLineToPoint(ctx, 15.8f, 3.1f);
            CGContextMoveToPoint(ctx, 12.2f, 4.9f);
            CGContextAddLineToPoint(ctx, 14.8f, 8.0f);
            CGContextStrokePath(ctx);
            [@"10" drawInRect:CGRectMake(5.5f, 8.4f, 13.0f, 9.0f)
                     withFont:[UIFont boldSystemFontOfSize:7.5f]
                lineBreakMode:NSLineBreakByClipping
                    alignment:NSTextAlignmentCenter];
            break;
        }
        case YT18IconFullscreenEnter: {
            CGContextSetLineWidth(ctx, 2.1f);
            CGContextMoveToPoint(ctx, 4.0f, 9.0f); CGContextAddLineToPoint(ctx, 4.0f, 4.0f); CGContextAddLineToPoint(ctx, 9.0f, 4.0f);
            CGContextMoveToPoint(ctx, 15.0f, 4.0f); CGContextAddLineToPoint(ctx, 20.0f, 4.0f); CGContextAddLineToPoint(ctx, 20.0f, 9.0f);
            CGContextMoveToPoint(ctx, 20.0f, 15.0f); CGContextAddLineToPoint(ctx, 20.0f, 20.0f); CGContextAddLineToPoint(ctx, 15.0f, 20.0f);
            CGContextMoveToPoint(ctx, 9.0f, 20.0f); CGContextAddLineToPoint(ctx, 4.0f, 20.0f); CGContextAddLineToPoint(ctx, 4.0f, 15.0f);
            CGContextStrokePath(ctx);
            break;
        }
        case YT18IconFullscreenExit: {
            CGContextSetLineWidth(ctx, 2.1f);
            CGContextMoveToPoint(ctx, 9.0f, 4.0f); CGContextAddLineToPoint(ctx, 9.0f, 9.0f); CGContextAddLineToPoint(ctx, 4.0f, 9.0f);
            CGContextMoveToPoint(ctx, 15.0f, 4.0f); CGContextAddLineToPoint(ctx, 15.0f, 9.0f); CGContextAddLineToPoint(ctx, 20.0f, 9.0f);
            CGContextMoveToPoint(ctx, 15.0f, 20.0f); CGContextAddLineToPoint(ctx, 15.0f, 15.0f); CGContextAddLineToPoint(ctx, 20.0f, 15.0f);
            CGContextMoveToPoint(ctx, 9.0f, 20.0f); CGContextAddLineToPoint(ctx, 9.0f, 15.0f); CGContextAddLineToPoint(ctx, 4.0f, 15.0f);
            CGContextStrokePath(ctx);
            break;
        }
        case YT18IconChevronDown: {
            CGContextSetLineWidth(ctx, 2.4f);
            CGContextMoveToPoint(ctx, 5.5f, 9.0f);
            CGContextAddLineToPoint(ctx, 12.0f, 15.5f);
            CGContextAddLineToPoint(ctx, 18.5f, 9.0f);
            CGContextStrokePath(ctx);
            break;
        }
        case YT18IconBookmark:
        case YT18IconBookmarkFilled: {
            CGContextBeginPath(ctx);
            CGContextMoveToPoint(ctx, 6.0f, 4.0f);
            CGContextAddLineToPoint(ctx, 18.0f, 4.0f);
            CGContextAddLineToPoint(ctx, 18.0f, 20.4f);
            CGContextAddLineToPoint(ctx, 12.0f, 15.8f);
            CGContextAddLineToPoint(ctx, 6.0f, 20.4f);
            CGContextClosePath(ctx);
            if (icon == YT18IconBookmarkFilled || filled) CGContextFillPath(ctx);
            else CGContextStrokePath(ctx);
            break;
        }
        case YT18IconShare: {
            CGContextSetLineWidth(ctx, 1.9f);
            CGContextMoveToPoint(ctx, 14.0f, 5.0f);
            CGContextAddLineToPoint(ctx, 20.0f, 10.5f);
            CGContextAddLineToPoint(ctx, 14.0f, 16.0f);
            CGContextMoveToPoint(ctx, 19.2f, 10.5f);
            CGContextAddQuadCurveToPoint(ctx, 7.5f, 10.5f, 4.5f, 18.5f);
            CGContextStrokePath(ctx);
            break;
        }
        case YT18IconServer: {
            UIBezierPath *r1 = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(3.5f, 4.5f, 17.0f, 6.0f) cornerRadius:1.8f];
            UIBezierPath *r2 = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(3.5f, 13.5f, 17.0f, 6.0f) cornerRadius:1.8f];
            r1.lineWidth = 1.8f; r2.lineWidth = 1.8f;
            [r1 stroke]; [r2 stroke];
            CGContextFillEllipseInRect(ctx, CGRectMake(6.2f, 6.6f, 1.8f, 1.8f));
            CGContextFillEllipseInRect(ctx, CGRectMake(6.2f, 15.6f, 1.8f, 1.8f));
            break;
        }
        case YT18IconAutoplay: {
            CGContextSetLineWidth(ctx, 1.8f);
            CGContextAddArc(ctx, 12.0f, 12.0f, 8.4f, 0.0f, (CGFloat)(M_PI * 2.0), 0);
            CGContextStrokePath(ctx);
            CGContextBeginPath(ctx);
            CGContextMoveToPoint(ctx, 10.0f, 8.4f);
            CGContextAddLineToPoint(ctx, 10.0f, 15.6f);
            CGContextAddLineToPoint(ctx, 16.0f, 12.0f);
            CGContextClosePath(ctx);
            CGContextFillPath(ctx);
            break;
        }
        case YT18IconClose: {
            CGContextSetLineWidth(ctx, 2.2f);
            CGContextMoveToPoint(ctx, 6.0f, 6.0f);
            CGContextAddLineToPoint(ctx, 18.0f, 18.0f);
            CGContextMoveToPoint(ctx, 18.0f, 6.0f);
            CGContextAddLineToPoint(ctx, 6.0f, 18.0f);
            CGContextStrokePath(ctx);
            break;
        }
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

UIImage *YT18ChannelAvatarImage(NSString *author, CGFloat size) {
    static NSCache *sAvatarCache = nil;
    if (!sAvatarCache) {
        sAvatarCache = [[NSCache alloc] init];
        sAvatarCache.countLimit = 80;
    }
    NSString *name = (author.length > 0) ? author : @"Y";
    NSString *initial = [[name substringToIndex:1] uppercaseString];
    unsigned int h = 2166136261u;
    for (NSUInteger i = 0; i < name.length; i++) {
        h ^= (unsigned int)[name characterAtIndex:i];
        h *= 16777619u;
    }
    NSUInteger palIdx = (NSUInteger)(h & 7u);
    NSString *key = [NSString stringWithFormat:@"%@_%lu_%.0f", initial, (unsigned long)palIdx, (double)size];
    UIImage *cached = [sAvatarCache objectForKey:key];
    if (cached) return cached;

    static const float sColors[8][3] = {
        { 0.90f, 0.22f, 0.28f },
        { 0.16f, 0.50f, 0.92f },
        { 0.15f, 0.66f, 0.48f },
        { 0.88f, 0.48f, 0.14f },
        { 0.56f, 0.30f, 0.86f },
        { 0.12f, 0.62f, 0.74f },
        { 0.82f, 0.24f, 0.58f },
        { 0.42f, 0.56f, 0.20f }
    };

    UIGraphicsBeginImageContextWithOptions(CGSizeMake(size, size), NO, [UIScreen mainScreen].scale);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    UIBezierPath *circle = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(0.0f, 0.0f, size, size)];
    [circle addClip];

    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    float r = sColors[palIdx][0], g = sColors[palIdx][1], b = sColors[palIdx][2];
    CGFloat comps[8] = {
        MIN(1.0f, r * 1.18f), MIN(1.0f, g * 1.18f), MIN(1.0f, b * 1.18f), 1.0f,
        r * 0.78f, g * 0.78f, b * 0.78f, 1.0f
    };
    CGGradientRef grad = CGGradientCreateWithColorComponents(cs, comps, NULL, 2);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0.0f, 0.0f), CGPointMake(size, size), 0);
    CGGradientRelease(grad);
    CGColorSpaceRelease(cs);

    UIFont *font = [UIFont boldSystemFontOfSize:roundf(size * 0.46f)];
    [[UIColor whiteColor] setFill];
    CGSize ts = [initial sizeWithFont:font];
    [initial drawInRect:CGRectMake(0.0f, (size - ts.height) * 0.5f, size, ts.height)
               withFont:font
          lineBreakMode:NSLineBreakByClipping
              alignment:NSTextAlignmentCenter];

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    if (img) [sAvatarCache setObject:img forKey:key];
    return img;
}

NSString *YT18FormatDuration(NSInteger seconds) {
    if (seconds <= 0) return @"TR\u1ef0C TI\u1ebeP";
    NSInteger hrs = seconds / 3600;
    NSInteger mins = (seconds - hrs * 3600) / 60;
    NSInteger secs = seconds - hrs * 3600 - mins * 60;
    if (hrs > 0) {
        return [NSString stringWithFormat:@"%ld:%02ld:%02ld", (long)hrs, (long)mins, (long)secs];
    }
    return [NSString stringWithFormat:@"%ld:%02ld", (long)mins, (long)secs];
}

NSString *YT18FormatViews(double views) {
    if (views <= 0.5) return @"";
    if (views >= 1000000000.0) {
        return [NSString stringWithFormat:@"%.1f T l\u01b0\u1ee3t xem", views / 1000000000.0];
    }
    if (views >= 1000000.0) {
        return [NSString stringWithFormat:@"%.1f Tr l\u01b0\u1ee3t xem", views / 1000000.0];
    }
    if (views >= 1000.0) {
        return [NSString stringWithFormat:@"%.0f N l\u01b0\u1ee3t xem", floor(views / 1000.0)];
    }
    return [NSString stringWithFormat:@"%.0f l\u01b0\u1ee3t xem", views];
}

NSString *YT18FormatRelativeDate(NSString *isoDate) {
    if (isoDate.length < 10) return @"";
    NSString *ymd = [isoDate substringToIndex:10];
    static NSDateFormatter *sFmt = nil;
    if (!sFmt) {
        sFmt = [[NSDateFormatter alloc] init];
        [sFmt setDateFormat:@"yyyy-MM-dd"];
        [sFmt setTimeZone:[NSTimeZone timeZoneForSecondsFromGMT:0]];
    }
    NSDate *d = [sFmt dateFromString:ymd];
    if (!d) return @"";
    double diff = [[NSDate date] timeIntervalSinceDate:d];
    if (diff < 0) return @"M\u1edbi \u0111\u0103ng";
    if (diff < 86400.0) return @"H\u00f4m nay";
    int days = (int)(diff / 86400.0);
    if (days < 7) return [NSString stringWithFormat:@"%d ng\u00e0y tr\u01b0\u1edbc", days];
    if (days < 30) return [NSString stringWithFormat:@"%d tu\u1ea7n tr\u01b0\u1edbc", days / 7];
    if (days < 365) return [NSString stringWithFormat:@"%d th\u00e1ng tr\u01b0\u1edbc", days / 30];
    return [NSString stringWithFormat:@"%d n\u0103m tr\u01b0\u1edbc", days / 365];
}

NSString *YT18FormatMetadataLine(NSString *author, double views, NSString *isoDate) {
    NSMutableArray *parts = [NSMutableArray array];
    if (author.length > 0) [parts addObject:author];
    NSString *vStr = YT18FormatViews(views);
    if (vStr.length > 0) [parts addObject:vStr];
    NSString *dStr = YT18FormatRelativeDate(isoDate);
    if (dStr.length > 0) [parts addObject:dStr];
    return [parts componentsJoinedByString:@" \u00b7 "];
}
