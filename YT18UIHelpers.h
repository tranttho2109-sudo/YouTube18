#import <UIKit/UIKit.h>

typedef enum {
    YT18IconHome = 0,
    YT18IconSearch,
    YT18IconLibrary,
    YT18IconSettings,
    YT18IconPlay,
    YT18IconPause,
    YT18IconRewind10,
    YT18IconForward10,
    YT18IconFullscreenEnter,
    YT18IconFullscreenExit,
    YT18IconChevronDown,
    YT18IconBookmark,
    YT18IconBookmarkFilled,
    YT18IconShare,
    YT18IconServer,
    YT18IconAutoplay,
    YT18IconClose
} YT18IconType;

UIColor *YT18BgColor(void);
UIColor *YT18SurfaceColor(void);
UIColor *YT18ChipBgColor(void);
UIColor *YT18ChipSelectedBgColor(void);
UIColor *YT18ChipSelectedTextColor(void);
UIColor *YT18TextPrimaryColor(void);
UIColor *YT18TextSecondaryColor(void);
UIColor *YT18SeparatorColor(void);
UIColor *YT18RedColor(void);

UIImage *YT18LogoBadgeImage(CGFloat height);
UIImage *YT18DrawIcon(YT18IconType icon, CGFloat size, UIColor *color, BOOL filled);
UIImage *YT18ChannelAvatarImage(NSString *author, CGFloat size);

NSString *YT18FormatDuration(NSInteger seconds);
NSString *YT18FormatViews(double views);
NSString *YT18FormatRelativeDate(NSString *isoDate);
NSString *YT18FormatMetadataLine(NSString *author, double views, NSString *isoDate);
