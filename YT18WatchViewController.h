#import <UIKit/UIKit.h>
#import "YT18Model.h"

@class YT18WatchViewController;

@protocol YT18WatchDelegate <NSObject>
- (void)watchControllerDidRequestMinimize:(YT18WatchViewController *)controller;
- (void)watchController:(YT18WatchViewController *)controller didUpdatePlayingState:(BOOL)isPlaying video:(YT18Video *)video;
@end

@interface YT18WatchViewController : UIViewController
@property (nonatomic, weak) id<YT18WatchDelegate> delegate;
@property (nonatomic, strong, readonly) YT18Video *currentVideo;
@property (nonatomic, assign, readonly) BOOL isPlaying;
@property (nonatomic, assign, readonly) BOOL isFullscreen;

- (void)playVideo:(YT18Video *)video;
- (void)togglePlayPause;
- (void)stopAndReset;
- (void)applyTheme;
- (void)detachPlayerForBackground;
- (void)reattachPlayerForForeground;
- (void)handleRemoteControlEvent:(UIEvent *)event;
- (void)exitFullscreenIfNeeded;
@end
