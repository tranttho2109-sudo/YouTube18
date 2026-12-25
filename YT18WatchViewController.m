#import "YT18WatchViewController.h"
#import "YT18UIHelpers.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <MediaPlayer/MediaPlayer.h>
#import <QuartzCore/QuartzCore.h>

// ============================================================================
// Native AVPlayerLayer UIView Wrapper
// ============================================================================
@interface YT18PlayerLayerView : UIView
- (AVPlayerLayer *)playerLayer;
@end

@implementation YT18PlayerLayerView
+ (Class)layerClass { return [AVPlayerLayer class]; }
- (AVPlayerLayer *)playerLayer { return (AVPlayerLayer *)self.layer; }
@end

// ============================================================================
// YouTube Red Custom Scrubber Bar
// ============================================================================
@interface YT18ScrubSlider : UIControl
@property (nonatomic, assign) float progress;
@property (nonatomic, assign) float buffered;
@property (nonatomic, assign) BOOL scrubbing;
@property (nonatomic, strong) UIView *trackBg;
@property (nonatomic, strong) UIView *trackBuf;
@property (nonatomic, strong) UIView *trackFill;
@property (nonatomic, strong) UIView *thumb;
@end

@implementation YT18ScrubSlider

- (id)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.trackBg = [[UIView alloc] initWithFrame:CGRectZero];
        self.trackBg.backgroundColor = [UIColor colorWithWhite:1.0f alpha:0.28f];
        self.trackBg.userInteractionEnabled = NO;
        self.trackBg.layer.cornerRadius = 1.5f;
        [self addSubview:self.trackBg];

        self.trackBuf = [[UIView alloc] initWithFrame:CGRectZero];
        self.trackBuf.backgroundColor = [UIColor colorWithWhite:1.0f alpha:0.46f];
        self.trackBuf.userInteractionEnabled = NO;
        self.trackBuf.layer.cornerRadius = 1.5f;
        [self addSubview:self.trackBuf];

        self.trackFill = [[UIView alloc] initWithFrame:CGRectZero];
        self.trackFill.backgroundColor = YT18RedColor();
        self.trackFill.userInteractionEnabled = NO;
        self.trackFill.layer.cornerRadius = 1.5f;
        [self addSubview:self.trackFill];

        self.thumb = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 12.0f, 12.0f)];
        self.thumb.backgroundColor = YT18RedColor();
        self.thumb.layer.cornerRadius = 6.0f;
        self.thumb.userInteractionEnabled = NO;
        [self addSubview:self.thumb];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat cy = floorf(self.bounds.size.height * 0.5f);
    CGFloat pad = 6.0f;
    CGFloat usable = MAX(1.0f, w - pad * 2.0f);
    CGFloat th = self.scrubbing ? 4.0f : 3.0f;
    self.trackBg.frame = CGRectMake(pad, cy - th * 0.5f, usable, th);
    self.trackBuf.frame = CGRectMake(pad, cy - th * 0.5f, usable * MAX(0.0f, MIN(1.0f, self.buffered)), th);
    CGFloat fillW = usable * MAX(0.0f, MIN(1.0f, self.progress));
    self.trackFill.frame = CGRectMake(pad, cy - th * 0.5f, fillW, th);
    CGFloat d = self.scrubbing ? 15.0f : 11.0f;
    self.thumb.layer.cornerRadius = d * 0.5f;
    self.thumb.frame = CGRectMake(pad + fillW - d * 0.5f, cy - d * 0.5f, d, d);
}

- (void)setProgress:(float)progress {
    _progress = MAX(0.0f, MIN(1.0f, progress));
    [self setNeedsLayout];
}

- (void)setBuffered:(float)buffered {
    _buffered = MAX(0.0f, MIN(1.0f, buffered));
    [self setNeedsLayout];
}

- (void)updateFromTouch:(UITouch *)touch {
    CGPoint p = [touch locationInView:self];
    CGFloat pad = 6.0f;
    CGFloat usable = MAX(1.0f, self.bounds.size.width - pad * 2.0f);
    self.progress = (float)((p.x - pad) / usable);
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    self.scrubbing = YES;
    [self updateFromTouch:touch];
    return YES;
}

- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    [self updateFromTouch:touch];
    return YES;
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    [self updateFromTouch:touch];
    self.scrubbing = NO;
    [self setNeedsLayout];
    [self sendActionsForControlEvents:UIControlEventEditingDidEnd];
}

- (void)cancelTrackingWithEvent:(UIEvent *)event {
    self.scrubbing = NO;
    [self setNeedsLayout];
    [self sendActionsForControlEvents:UIControlEventEditingDidEnd];
}

@end

// ============================================================================
// Compact Related Video Cell (Up Next)
// ============================================================================
@interface YT18RelatedCell : UITableViewCell
@property (nonatomic, strong) UIImageView *thumbView;
@property (nonatomic, strong) UILabel *durationBadge;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, copy) NSString *boundURL;
- (void)configureWithVideo:(YT18Video *)video;
@end

@implementation YT18RelatedCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.thumbView = [[UIImageView alloc] initWithFrame:CGRectZero];
        self.thumbView.contentMode = UIViewContentModeScaleAspectFill;
        self.thumbView.clipsToBounds = YES;
        self.thumbView.layer.cornerRadius = 7.0f;
        self.thumbView.backgroundColor = [UIColor colorWithWhite:0.16f alpha:1.0f];
        [self.contentView addSubview:self.thumbView];

        self.durationBadge = [[UILabel alloc] initWithFrame:CGRectZero];
        self.durationBadge.font = [UIFont boldSystemFontOfSize:10.0f];
        self.durationBadge.textColor = [UIColor whiteColor];
        self.durationBadge.textAlignment = NSTextAlignmentCenter;
        self.durationBadge.layer.cornerRadius = 3.5f;
        self.durationBadge.clipsToBounds = YES;
        [self.thumbView addSubview:self.durationBadge];

        self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        self.titleLabel.font = [UIFont boldSystemFontOfSize:13.0f];
        self.titleLabel.numberOfLines = 2;
        self.titleLabel.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:self.titleLabel];

        self.metaLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        self.metaLabel.font = [UIFont systemFontOfSize:11.5f];
        self.metaLabel.numberOfLines = 2;
        self.metaLabel.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:self.metaLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    self.thumbView.frame = CGRectMake(12.0f, 8.0f, 128.0f, 72.0f);

    CGSize ds = [self.durationBadge.text sizeWithFont:self.durationBadge.font];
    CGFloat dw = ds.width + 8.0f;
    self.durationBadge.frame = CGRectMake(128.0f - dw - 5.0f, 72.0f - 17.0f - 4.0f, dw, 16.0f);

    CGFloat tx = 150.0f;
    CGFloat tw = MAX(60.0f, w - tx - 12.0f);
    self.titleLabel.frame = CGRectMake(tx, 8.0f, tw, 34.0f);
    self.metaLabel.frame = CGRectMake(tx, 44.0f, tw, 32.0f);
}

- (void)configureWithVideo:(YT18Video *)video {
    self.backgroundColor = YT18BgColor();
    self.contentView.backgroundColor = YT18BgColor();
    self.titleLabel.textColor = YT18TextPrimaryColor();
    self.metaLabel.textColor = YT18TextSecondaryColor();

    self.titleLabel.text = video.title;
    self.metaLabel.text = YT18FormatMetadataLine(video.author, video.viewCount, video.publishedDate);
    self.durationBadge.text = YT18FormatDuration(video.durationSeconds);
    self.durationBadge.backgroundColor = (video.durationSeconds <= 0)
        ? YT18RedColor()
        : [UIColor colorWithWhite:0.0f alpha:0.78f];

    self.boundURL = video.thumbnailURL;
    UIImage *cached = [[YT18ImageCache sharedCache] cachedImageForURL:video.thumbnailURL];
    self.thumbView.image = cached;
    if (!cached && video.thumbnailURL.length > 0) {
        NSString *expected = [video.thumbnailURL copy];
        __weak YT18RelatedCell *weakSelf = self;
        [[YT18ImageCache sharedCache] loadImageForURL:expected completion:^(UIImage *img) {
            if (weakSelf && [weakSelf.boundURL isEqualToString:expected] && img) {
                weakSelf.thumbView.image = img;
            }
        }];
    }
    [self setNeedsLayout];
}

@end

// ============================================================================
// YT18WatchViewController
// ============================================================================
static void *kYT18PlayerItemStatusCtx = &kYT18PlayerItemStatusCtx;
static void *kYT18PlayerItemBufferCtx = &kYT18PlayerItemBufferCtx;

@interface YT18WatchViewController () <UITableViewDataSource, UITableViewDelegate, NSURLConnectionDataDelegate>
@property (nonatomic, strong, readwrite) YT18Video *currentVideo;
@property (nonatomic, assign, readwrite) BOOL isPlaying;
@property (nonatomic, assign, readwrite) BOOL isFullscreen;
@property (nonatomic, assign) BOOL manualFullscreen;

@property (nonatomic, strong) UIView *playerContainer;
@property (nonatomic, strong) YT18PlayerLayerView *playerView;
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, strong) AVPlayerItem *currentItem;
@property (nonatomic, strong) id timeObserver;
@property (nonatomic, strong) NSURLConnection *probeConn;
@property (nonatomic, assign) NSUInteger probeToken;

@property (nonatomic, strong) UIView *overlayView;
@property (nonatomic, strong) UIButton *minimizeBtn;
@property (nonatomic, strong) UILabel *overlayTitleLabel;
@property (nonatomic, strong) UIButton *serverCycleBtn;
@property (nonatomic, strong) UIButton *rewindBtn;
@property (nonatomic, strong) UIButton *playPauseBtn;
@property (nonatomic, strong) UIButton *forwardBtn;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) YT18ScrubSlider *scrubber;
@property (nonatomic, strong) UIButton *fullscreenBtn;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *seekToastLabel;
@property (nonatomic, strong) UIView *errorOverlay;
@property (nonatomic, strong) UILabel *errorLabel;
@property (nonatomic, strong) UIButton *retryBtn;
@property (nonatomic, assign) BOOL overlayVisible;

@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIView *headerContainer;
@property (nonatomic, strong) UILabel *videoTitleLabel;
@property (nonatomic, strong) UILabel *videoMetaLabel;
@property (nonatomic, strong) UILabel *descLabel;
@property (nonatomic, assign) BOOL descExpanded;
@property (nonatomic, strong) UIImageView *channelAvatarView;
@property (nonatomic, strong) UILabel *channelNameLabel;
@property (nonatomic, strong) UILabel *serverBadgeLabel;
@property (nonatomic, strong) UIScrollView *actionsScroll;
@property (nonatomic, strong) UIButton *savePillBtn;
@property (nonatomic, strong) UIButton *autoplayPillBtn;
@property (nonatomic, strong) UIButton *sharePillBtn;
@property (nonatomic, strong) UIButton *switchServerPillBtn;
@property (nonatomic, strong) UILabel *upNextLabel;

@property (nonatomic, strong) NSArray *relatedVideos;
@property (nonatomic, strong) NSArray *serverFallbackList;
@property (nonatomic, assign) NSUInteger currentServerAttempt;
@property (nonatomic, assign) BOOL detachedForBackground;
@property (nonatomic, assign) double cachedDuration;
@end

@implementation YT18WatchViewController

- (void)dealloc {
    [self teardownPlayerItem];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = YT18BgColor();
    self.relatedVideos = [NSArray array];
    self.overlayVisible = YES;

    [self buildPlayerArea];
    [self buildWatchTable];
    [self applyTheme];
}

- (void)buildPlayerArea {
    self.playerContainer = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 180.0f)];
    self.playerContainer.backgroundColor = [UIColor blackColor];
    self.playerContainer.clipsToBounds = YES;
    [self.view addSubview:self.playerContainer];

    self.playerView = [[YT18PlayerLayerView alloc] initWithFrame:self.playerContainer.bounds];
    self.playerView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.playerView.backgroundColor = [UIColor blackColor];
    [self.playerView playerLayer].videoGravity = AVLayerVideoGravityResizeAspect;
    [self.playerContainer addSubview:self.playerView];

    UITapGestureRecognizer *singleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onVideoSingleTap:)];
    singleTap.numberOfTapsRequired = 1;
    UITapGestureRecognizer *doubleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onVideoDoubleTap:)];
    doubleTap.numberOfTapsRequired = 2;
    [singleTap requireGestureRecognizerToFail:doubleTap];
    [self.playerContainer addGestureRecognizer:singleTap];
    [self.playerContainer addGestureRecognizer:doubleTap];

    // Overlay Controls
    self.overlayView = [[UIView alloc] initWithFrame:self.playerContainer.bounds];
    self.overlayView.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.42f];
    [self.playerContainer addSubview:self.overlayView];

    self.minimizeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.minimizeBtn setImage:YT18DrawIcon(YT18IconChevronDown, 22.0f, [UIColor whiteColor], NO) forState:UIControlStateNormal];
    [self.minimizeBtn addTarget:self action:@selector(onMinimizeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.overlayView addSubview:self.minimizeBtn];

    self.overlayTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.overlayTitleLabel.font = [UIFont boldSystemFontOfSize:13.0f];
    self.overlayTitleLabel.textColor = [UIColor whiteColor];
    self.overlayTitleLabel.backgroundColor = [UIColor clearColor];
    [self.overlayView addSubview:self.overlayTitleLabel];

    self.serverCycleBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.serverCycleBtn setImage:YT18DrawIcon(YT18IconServer, 18.0f, [UIColor whiteColor], NO) forState:UIControlStateNormal];
    [self.serverCycleBtn addTarget:self action:@selector(onCycleServerTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.overlayView addSubview:self.serverCycleBtn];

    self.rewindBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.rewindBtn.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.45f];
    self.rewindBtn.layer.cornerRadius = 20.0f;
    [self.rewindBtn setImage:YT18DrawIcon(YT18IconRewind10, 22.0f, [UIColor whiteColor], NO) forState:UIControlStateNormal];
    [self.rewindBtn addTarget:self action:@selector(onRewind10) forControlEvents:UIControlEventTouchUpInside];
    [self.overlayView addSubview:self.rewindBtn];

    self.playPauseBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.playPauseBtn.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.55f];
    self.playPauseBtn.layer.cornerRadius = 26.0f;
    [self.playPauseBtn setImage:YT18DrawIcon(YT18IconPause, 26.0f, [UIColor whiteColor], YES) forState:UIControlStateNormal];
    [self.playPauseBtn addTarget:self action:@selector(onPlayPauseTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.overlayView addSubview:self.playPauseBtn];

    self.forwardBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.forwardBtn.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.45f];
    self.forwardBtn.layer.cornerRadius = 20.0f;
    [self.forwardBtn setImage:YT18DrawIcon(YT18IconForward10, 22.0f, [UIColor whiteColor], NO) forState:UIControlStateNormal];
    [self.forwardBtn addTarget:self action:@selector(onForward10) forControlEvents:UIControlEventTouchUpInside];
    [self.overlayView addSubview:self.forwardBtn];

    self.timeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.timeLabel.font = [UIFont boldSystemFontOfSize:11.0f];
    self.timeLabel.textColor = [UIColor whiteColor];
    self.timeLabel.backgroundColor = [UIColor clearColor];
    self.timeLabel.text = @"0:00 / 0:00";
    [self.overlayView addSubview:self.timeLabel];

    self.scrubber = [[YT18ScrubSlider alloc] initWithFrame:CGRectZero];
    [self.scrubber addTarget:self action:@selector(onScrubberChanged:) forControlEvents:UIControlEventValueChanged];
    [self.scrubber addTarget:self action:@selector(onScrubberEnded:) forControlEvents:UIControlEventEditingDidEnd];
    [self.overlayView addSubview:self.scrubber];

    self.fullscreenBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.fullscreenBtn setImage:YT18DrawIcon(YT18IconFullscreenEnter, 19.0f, [UIColor whiteColor], NO) forState:UIControlStateNormal];
    [self.fullscreenBtn addTarget:self action:@selector(onFullscreenTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.overlayView addSubview:self.fullscreenBtn];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhiteLarge];
    self.spinner.hidesWhenStopped = YES;
    [self.playerContainer addSubview:self.spinner];

    self.seekToastLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.seekToastLabel.font = [UIFont boldSystemFontOfSize:12.5f];
    self.seekToastLabel.textColor = [UIColor whiteColor];
    self.seekToastLabel.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.68f];
    self.seekToastLabel.textAlignment = NSTextAlignmentCenter;
    self.seekToastLabel.layer.cornerRadius = 14.0f;
    self.seekToastLabel.clipsToBounds = YES;
    self.seekToastLabel.alpha = 0.0f;
    self.seekToastLabel.userInteractionEnabled = NO;
    [self.playerContainer addSubview:self.seekToastLabel];

    // Error overlay
    self.errorOverlay = [[UIView alloc] initWithFrame:CGRectZero];
    self.errorOverlay.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.82f];
    self.errorOverlay.hidden = YES;
    [self.playerContainer addSubview:self.errorOverlay];

    self.errorLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.errorLabel.font = [UIFont systemFontOfSize:12.5f];
    self.errorLabel.textColor = [UIColor colorWithWhite:0.92f alpha:1.0f];
    self.errorLabel.textAlignment = NSTextAlignmentCenter;
    self.errorLabel.numberOfLines = 2;
    self.errorLabel.backgroundColor = [UIColor clearColor];
    [self.errorOverlay addSubview:self.errorLabel];

    self.retryBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.retryBtn.backgroundColor = YT18RedColor();
    self.retryBtn.layer.cornerRadius = 15.0f;
    self.retryBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.5f];
    [self.retryBtn setTitle:@"Th\u1eed l\u1ea1i / \u0110\u1ed5i server" forState:UIControlStateNormal];
    [self.retryBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.retryBtn addTarget:self action:@selector(onCycleServerTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.errorOverlay addSubview:self.retryBtn];
}

- (UIButton *)makePillButtonWithTitle:(NSString *)title icon:(YT18IconType)icon action:(SEL)sel {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.layer.cornerRadius = 16.0f;
    b.titleLabel.font = [UIFont boldSystemFontOfSize:12.0f];
    b.contentEdgeInsets = UIEdgeInsetsMake(0.0f, 12.0f, 0.0f, 12.0f);
    b.imageEdgeInsets = UIEdgeInsetsMake(0.0f, -4.0f, 0.0f, 4.0f);
    [b setTitle:title forState:UIControlStateNormal];
    [b setImage:YT18DrawIcon(icon, 15.0f, YT18TextPrimaryColor(), NO) forState:UIControlStateNormal];
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (void)buildWatchTable {
    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 88.0f;
    [self.view addSubview:self.tableView];

    self.headerContainer = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, 320.0f, 220.0f)];

    self.videoTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.videoTitleLabel.font = [UIFont boldSystemFontOfSize:16.0f];
    self.videoTitleLabel.numberOfLines = 3;
    self.videoTitleLabel.backgroundColor = [UIColor clearColor];
    [self.headerContainer addSubview:self.videoTitleLabel];

    self.videoMetaLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.videoMetaLabel.font = [UIFont systemFontOfSize:12.0f];
    self.videoMetaLabel.backgroundColor = [UIColor clearColor];
    self.videoMetaLabel.userInteractionEnabled = YES;
    UITapGestureRecognizer *descTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onToggleDescription)];
    [self.videoMetaLabel addGestureRecognizer:descTap];
    [self.headerContainer addSubview:self.videoMetaLabel];

    self.descLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.descLabel.font = [UIFont systemFontOfSize:12.0f];
    self.descLabel.numberOfLines = 0;
    self.descLabel.backgroundColor = [UIColor clearColor];
    self.descLabel.hidden = YES;
    [self.headerContainer addSubview:self.descLabel];

    self.channelAvatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.channelAvatarView.layer.cornerRadius = 17.0f;
    self.channelAvatarView.clipsToBounds = YES;
    [self.headerContainer addSubview:self.channelAvatarView];

    self.channelNameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.channelNameLabel.font = [UIFont boldSystemFontOfSize:13.5f];
    self.channelNameLabel.backgroundColor = [UIColor clearColor];
    [self.headerContainer addSubview:self.channelNameLabel];

    self.serverBadgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.serverBadgeLabel.font = [UIFont boldSystemFontOfSize:10.5f];
    self.serverBadgeLabel.textAlignment = NSTextAlignmentCenter;
    self.serverBadgeLabel.layer.cornerRadius = 10.0f;
    self.serverBadgeLabel.clipsToBounds = YES;
    [self.headerContainer addSubview:self.serverBadgeLabel];

    self.actionsScroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.actionsScroll.showsHorizontalScrollIndicator = NO;
    [self.headerContainer addSubview:self.actionsScroll];

    self.savePillBtn = [self makePillButtonWithTitle:@"L\u01b0u" icon:YT18IconBookmark action:@selector(onToggleSaveVideo)];
    self.autoplayPillBtn = [self makePillButtonWithTitle:@"T\u1ef1 ph\u00e1t" icon:YT18IconAutoplay action:@selector(onToggleAutoplay)];
    self.sharePillBtn = [self makePillButtonWithTitle:@"Sao ch\u00e9p link" icon:YT18IconShare action:@selector(onCopyLink)];
    self.switchServerPillBtn = [self makePillButtonWithTitle:@"\u0110\u1ed5i server" icon:YT18IconServer action:@selector(onCycleServerTapped)];
    [self.actionsScroll addSubview:self.savePillBtn];
    [self.actionsScroll addSubview:self.autoplayPillBtn];
    [self.actionsScroll addSubview:self.sharePillBtn];
    [self.actionsScroll addSubview:self.switchServerPillBtn];

    self.upNextLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.upNextLabel.font = [UIFont boldSystemFontOfSize:14.0f];
    self.upNextLabel.text = @"Video ti\u1ebfp theo";
    self.upNextLabel.backgroundColor = [UIColor clearColor];
    [self.headerContainer addSubview:self.upNextLabel];
}

- (void)applyTheme {
    self.view.backgroundColor = YT18BgColor();
    self.tableView.backgroundColor = YT18BgColor();
    self.headerContainer.backgroundColor = YT18BgColor();
    self.videoTitleLabel.textColor = YT18TextPrimaryColor();
    self.videoMetaLabel.textColor = YT18TextSecondaryColor();
    self.descLabel.textColor = YT18TextSecondaryColor();
    self.channelNameLabel.textColor = YT18TextPrimaryColor();
    self.serverBadgeLabel.backgroundColor = YT18ChipBgColor();
    self.serverBadgeLabel.textColor = YT18TextSecondaryColor();
    self.upNextLabel.textColor = YT18TextPrimaryColor();

    NSArray *pills = [NSArray arrayWithObjects:self.savePillBtn, self.autoplayPillBtn, self.sharePillBtn, self.switchServerPillBtn, nil];
    for (UIButton *b in pills) {
        b.backgroundColor = YT18ChipBgColor();
        [b setTitleColor:YT18TextPrimaryColor() forState:UIControlStateNormal];
    }
    [self refreshActionPills];
    [self.tableView reloadData];
}

- (void)refreshActionPills {
    BOOL saved = self.currentVideo ? [[YT18LibraryStore sharedStore] isVideoSaved:self.currentVideo.videoId] : NO;
    [self.savePillBtn setTitle:(saved ? @"\u0110\u00e3 l\u01b0u" : @"L\u01b0u") forState:UIControlStateNormal];
    [self.savePillBtn setImage:YT18DrawIcon(saved ? YT18IconBookmarkFilled : YT18IconBookmark, 15.0f,
                                            saved ? YT18RedColor() : YT18TextPrimaryColor(), saved)
                      forState:UIControlStateNormal];

    BOOL autoOn = [YT18Config sharedConfig].autoplayEnabled;
    [self.autoplayPillBtn setTitle:(autoOn ? @"T\u1ef1 ph\u00e1t: B\u1eadt" : @"T\u1ef1 ph\u00e1t: T\u1eaft") forState:UIControlStateNormal];
    [self.autoplayPillBtn setImage:YT18DrawIcon(YT18IconAutoplay, 15.0f,
                                                autoOn ? YT18RedColor() : YT18TextSecondaryColor(), NO)
                          forState:UIControlStateNormal];

    [self.sharePillBtn setImage:YT18DrawIcon(YT18IconShare, 15.0f, YT18TextPrimaryColor(), NO) forState:UIControlStateNormal];
    [self.switchServerPillBtn setImage:YT18DrawIcon(YT18IconServer, 15.0f, YT18TextPrimaryColor(), NO) forState:UIControlStateNormal];
}

- (void)layoutWatchHeader {
    CGFloat w = self.view.bounds.size.width;
    if (w < 100.0f) w = 320.0f;
    CGFloat pad = 14.0f;
    CGFloat textW = w - pad * 2.0f;

    CGFloat y = 12.0f;
    CGSize ts = [self.videoTitleLabel.text sizeWithFont:self.videoTitleLabel.font
                                      constrainedToSize:CGSizeMake(textW, 64.0f)
                                          lineBreakMode:NSLineBreakByTruncatingTail];
    self.videoTitleLabel.frame = CGRectMake(pad, y, textW, MAX(20.0f, ceilf(ts.height)));
    y = CGRectGetMaxY(self.videoTitleLabel.frame) + 5.0f;

    self.videoMetaLabel.frame = CGRectMake(pad, y, textW, 17.0f);
    y = CGRectGetMaxY(self.videoMetaLabel.frame) + 6.0f;

    if (self.descExpanded && self.currentVideo.descriptionText.length > 0) {
        self.descLabel.hidden = NO;
        self.descLabel.text = self.currentVideo.descriptionText;
        CGSize ds = [self.descLabel.text sizeWithFont:self.descLabel.font
                                    constrainedToSize:CGSizeMake(textW, 240.0f)
                                        lineBreakMode:NSLineBreakByWordWrapping];
        self.descLabel.frame = CGRectMake(pad, y, textW, ceilf(ds.height) + 4.0f);
        y = CGRectGetMaxY(self.descLabel.frame) + 8.0f;
    } else {
        self.descLabel.hidden = YES;
    }

    // Channel row
    self.channelAvatarView.frame = CGRectMake(pad, y + 2.0f, 34.0f, 34.0f);
    self.serverBadgeLabel.frame = CGRectMake(w - pad - 74.0f, y + 9.0f, 74.0f, 20.0f);
    self.channelNameLabel.frame = CGRectMake(pad + 44.0f, y + 9.0f, w - pad * 2.0f - 44.0f - 80.0f, 20.0f);
    y += 46.0f;

    // Action pills row
    self.actionsScroll.frame = CGRectMake(0.0f, y, w, 36.0f);
    CGFloat px = pad;
    NSArray *pills = [NSArray arrayWithObjects:self.savePillBtn, self.autoplayPillBtn, self.sharePillBtn, self.switchServerPillBtn, nil];
    for (UIButton *b in pills) {
        [b sizeToFit];
        CGFloat bw = MAX(76.0f, b.bounds.size.width + 6.0f);
        b.frame = CGRectMake(px, 2.0f, bw, 32.0f);
        px += bw + 8.0f;
    }
    self.actionsScroll.contentSize = CGSizeMake(px + pad, 36.0f);
    y += 46.0f;

    self.upNextLabel.frame = CGRectMake(pad, y, textW, 22.0f);
    y += 26.0f;

    self.headerContainer.frame = CGRectMake(0.0f, 0.0f, w, y);
    self.tableView.tableHeaderView = self.headerContainer;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutPlayerAndTable];
}

- (void)layoutPlayerAndTable {
    CGSize sz = self.view.bounds.size;
    if (sz.width < 100.0f || sz.height < 100.0f) return;

    BOOL nativeLandscape = (sz.width > sz.height);
    self.isFullscreen = nativeLandscape || self.manualFullscreen;

    if (nativeLandscape) {
        self.playerContainer.transform = CGAffineTransformIdentity;
        self.playerContainer.frame = CGRectMake(0.0f, 0.0f, sz.width, sz.height);
        self.tableView.hidden = YES;
    } else if (self.manualFullscreen) {
        // Rotate player smoothly 90 deg clockwise to fill portrait screen edge-to-edge
        self.playerContainer.transform = CGAffineTransformIdentity;
        self.playerContainer.bounds = CGRectMake(0.0f, 0.0f, sz.height, sz.width);
        self.playerContainer.center = CGPointMake(sz.width * 0.5f, sz.height * 0.5f);
        self.playerContainer.transform = CGAffineTransformMakeRotation((CGFloat)M_PI_2);
        self.tableView.hidden = YES;
    } else {
        self.playerContainer.transform = CGAffineTransformIdentity;
        CGFloat ph = roundf(sz.width * 9.0f / 16.0f);
        self.playerContainer.frame = CGRectMake(0.0f, 0.0f, sz.width, ph);
        self.tableView.hidden = NO;
        self.tableView.frame = CGRectMake(0.0f, ph, sz.width, MAX(0.0f, sz.height - ph));
        [self layoutWatchHeader];
    }

    CGRect pb = self.playerContainer.bounds;
    self.playerView.frame = pb;
    self.overlayView.frame = pb;
    self.errorOverlay.frame = pb;
    self.spinner.center = CGPointMake(pb.size.width * 0.5f, pb.size.height * 0.5f);

    // Overlay layout
    CGFloat pw = pb.size.width;
    CGFloat ph = pb.size.height;
    self.minimizeBtn.frame = CGRectMake(6.0f, 6.0f, 38.0f, 34.0f);
    self.serverCycleBtn.frame = CGRectMake(pw - 44.0f, 6.0f, 38.0f, 34.0f);
    self.overlayTitleLabel.frame = CGRectMake(48.0f, 12.0f, MAX(40.0f, pw - 96.0f), 22.0f);
    self.overlayTitleLabel.hidden = !self.isFullscreen;

    CGFloat cy = ph * 0.5f;
    CGFloat cx = pw * 0.5f;
    self.playPauseBtn.frame = CGRectMake(cx - 26.0f, cy - 26.0f, 52.0f, 52.0f);
    self.rewindBtn.frame = CGRectMake(cx - 26.0f - 58.0f, cy - 20.0f, 40.0f, 40.0f);
    self.forwardBtn.frame = CGRectMake(cx + 26.0f + 18.0f, cy - 20.0f, 40.0f, 40.0f);

    self.fullscreenBtn.frame = CGRectMake(pw - 40.0f, ph - 38.0f, 36.0f, 34.0f);
    [self.fullscreenBtn setImage:YT18DrawIcon(self.isFullscreen ? YT18IconFullscreenExit : YT18IconFullscreenEnter,
                                              19.0f, [UIColor whiteColor], NO)
                        forState:UIControlStateNormal];

    self.timeLabel.frame = CGRectMake(12.0f, ph - 36.0f, 120.0f, 18.0f);
    self.scrubber.frame = CGRectMake(6.0f, ph - 22.0f, pw - 48.0f, 22.0f);

    self.errorLabel.frame = CGRectMake(20.0f, cy - 36.0f, pw - 40.0f, 36.0f);
    self.retryBtn.frame = CGRectMake(cx - 86.0f, cy + 8.0f, 172.0f, 32.0f);

    [[UIApplication sharedApplication] setStatusBarHidden:self.isFullscreen withAnimation:UIStatusBarAnimationFade];
}

- (void)exitFullscreenIfNeeded {
    if (self.manualFullscreen) {
        self.manualFullscreen = NO;
        [UIView animateWithDuration:0.24 animations:^{
            [self layoutPlayerAndTable];
        }];
    }
}

// ============================================================================
// Playback Engine + Auto 3-Server Fallback
// ============================================================================
- (void)teardownPlayerItem {
    self.probeToken++;
    if (self.probeConn) {
        [self.probeConn cancel];
        self.probeConn = nil;
    }
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(autoHideOverlay) object:nil];
    if (self.timeObserver && self.player) {
        [self.player removeTimeObserver:self.timeObserver];
        self.timeObserver = nil;
    }
    if (self.currentItem) {
        @try {
            [self.currentItem removeObserver:self forKeyPath:@"status" context:kYT18PlayerItemStatusCtx];
            [self.currentItem removeObserver:self forKeyPath:@"loadedTimeRanges" context:kYT18PlayerItemBufferCtx];
        } @catch (NSException *ex) {
        }
        [[NSNotificationCenter defaultCenter] removeObserver:self name:AVPlayerItemDidPlayToEndTimeNotification object:self.currentItem];
        [[NSNotificationCenter defaultCenter] removeObserver:self name:AVPlayerItemFailedToPlayToEndTimeNotification object:self.currentItem];
        self.currentItem = nil;
    }
    if (self.player) {
        [self.player pause];
        self.player = nil;
    }
    [self.playerView playerLayer].player = nil;
    self.isPlaying = NO;
}

- (void)stopAndReset {
    [self teardownPlayerItem];
    self.currentVideo = nil;
    [MPNowPlayingInfoCenter defaultCenter].nowPlayingInfo = nil;
    [self.delegate watchController:self didUpdatePlayingState:NO video:nil];
}

- (void)playVideo:(YT18Video *)video {
    if (!video || video.videoId.length == 0) return;
    self.currentVideo = video;
    self.descExpanded = NO;
    self.cachedDuration = (double)video.durationSeconds;
    self.scrubber.progress = 0.0f;
    self.scrubber.buffered = 0.0f;
    self.timeLabel.text = [NSString stringWithFormat:@"0:00 / %@", YT18FormatDuration(video.durationSeconds)];

    self.videoTitleLabel.text = video.title;
    self.overlayTitleLabel.text = video.title;
    NSString *meta = YT18FormatMetadataLine(video.author, video.viewCount, video.publishedDate);
    if (video.descriptionText.length > 0) {
        meta = [meta stringByAppendingString:@"  \u2022  xem th\u00eam"];
    }
    self.videoMetaLabel.text = meta;
    self.channelNameLabel.text = video.author;
    self.channelAvatarView.image = YT18ChannelAvatarImage(video.author, 34.0f);
    [self refreshActionPills];
    [self layoutWatchHeader];

    [[YT18LibraryStore sharedStore] recordWatchedVideo:video];

    self.serverFallbackList = [[YT18APIClient sharedClient] fallbackServerBaseURLs];
    self.currentServerAttempt = 0;
    [self startStreamWithCurrentAttempt];

    // Fetch related videos in parallel
    self.relatedVideos = [NSArray array];
    [self.tableView reloadData];
    NSString *expectedVid = [video.videoId copy];
    __weak YT18WatchViewController *weakSelf = self;
    [[YT18APIClient sharedClient] fetchRelatedForVideoId:expectedVid completion:^(NSArray *videos, NSError *err) {
        if (!weakSelf || ![weakSelf.currentVideo.videoId isEqualToString:expectedVid]) return;
        weakSelf.relatedVideos = videos ? videos : [NSArray array];
        [weakSelf.tableView reloadData];
    }];
}

- (void)startStreamWithCurrentAttempt {
    [self teardownPlayerItem];
    if (!self.currentVideo) return;
    if (self.currentServerAttempt >= self.serverFallbackList.count) {
        [self.spinner stopAnimating];
        self.errorOverlay.hidden = NO;
        self.errorLabel.text = (self.currentVideo.durationSeconds <= 0)
            ? @"Video ph\u00e1t tr\u1ef1c ti\u1ebfp ch\u01b0a h\u1ed7 tr\u1ee3 tr\u00ean TubeRepair."
            : @"Kh\u00f4ng t\u1ea3i \u0111\u01b0\u1ee3c lu\u1ed3ng video t\u1eeb c\u00e1c m\u00e1y ch\u1ee7.";
        [self.delegate watchController:self didUpdatePlayingState:NO video:self.currentVideo];
        return;
    }

    NSString *base = [self.serverFallbackList objectAtIndex:self.currentServerAttempt];
    NSURL *streamURL = [[YT18APIClient sharedClient] streamURLForVideoId:self.currentVideo.videoId serverBaseURL:base];
    self.serverBadgeLabel.text = ([base rangeOfString:@"hdtuberepair"].location != NSNotFound) ? @"HD 720p"
        : (([base rangeOfString:@"litten"].location != NSNotFound) ? @"Litten" : @"TubeRepair");

    self.errorOverlay.hidden = YES;
    [self.spinner startAnimating];
    [self setOverlayVisibleAnimated:YES autoHide:NO];

    // Probe stream redirect first so we catch 404s and TubeRepair's /geterrorvideo Rickroll instantly!
    self.probeToken++;
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:streamURL
                                                       cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                   timeoutInterval:12.0];
    [req setValue:@"bytes=0-1" forHTTPHeaderField:@"Range"];
    [req setValue:@"AppleCoreMedia/1.0.0.10B329 (iPhone; U; CPU OS 6_1_3 like Mac OS X)" forHTTPHeaderField:@"User-Agent"];
    self.probeConn = [[NSURLConnection alloc] initWithRequest:req delegate:self startImmediately:YES];
}

- (void)beginAVPlaybackWithResolvedURL:(NSURL *)playURL {
    if (!self.currentVideo || !playURL) return;
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:playURL options:nil];
    self.currentItem = [AVPlayerItem playerItemWithAsset:asset];
    [self.currentItem addObserver:self forKeyPath:@"status" options:NSKeyValueObservingOptionNew context:kYT18PlayerItemStatusCtx];
    [self.currentItem addObserver:self forKeyPath:@"loadedTimeRanges" options:NSKeyValueObservingOptionNew context:kYT18PlayerItemBufferCtx];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onItemFinished:)
                                                 name:AVPlayerItemDidPlayToEndTimeNotification object:self.currentItem];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onItemFailed:)
                                                 name:AVPlayerItemFailedToPlayToEndTimeNotification object:self.currentItem];

    self.player = [AVPlayer playerWithPlayerItem:self.currentItem];
    if (!self.detachedForBackground) {
        [self.playerView playerLayer].player = self.player;
    }

    __weak YT18WatchViewController *weakSelf = self;
    self.timeObserver = [self.player addPeriodicTimeObserverForInterval:CMTimeMake(1, 2)
                                                                  queue:dispatch_get_main_queue()
                                                             usingBlock:^(CMTime time) {
        [weakSelf updatePlaybackProgress:time];
    }];

    [self.player play];
    self.isPlaying = YES;
    [self updatePlayPauseIcon];
    [self updateNowPlayingInfo];
    [self.delegate watchController:self didUpdatePlayingState:YES video:self.currentVideo];
}

- (void)connection:(NSURLConnection *)connection didReceiveResponse:(NSURLResponse *)response {
    if (connection != self.probeConn) return;
    [connection cancel];
    self.probeConn = nil;

    NSInteger status = 0;
    NSString *ct = @"";
    if ([response isKindOfClass:[NSHTTPURLResponse class]]) {
        NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
        status = http.statusCode;
        NSString *rawCT = [[http allHeaderFields] objectForKey:@"Content-Type"];
        if (rawCT) ct = [rawCT lowercaseString];
    }
    NSString *finalStr = response.URL ? response.URL.absoluteString : @"";
    BOOL isRickrollError = ([finalStr rangeOfString:@"geterrorvideo" options:NSCaseInsensitiveSearch].location != NSNotFound);
    BOOL isHTML = ([ct rangeOfString:@"text/html"].location != NSNotFound);

    if ((status == 200 || status == 206) && !isRickrollError && !isHTML && response.URL) {
        [self beginAVPlaybackWithResolvedURL:response.URL];
    } else {
        self.currentServerAttempt++;
        [self startStreamWithCurrentAttempt];
    }
}

- (void)connection:(NSURLConnection *)connection didFailWithError:(NSError *)error {
    if (connection != self.probeConn) return;
    self.probeConn = nil;
    self.currentServerAttempt++;
    [self startStreamWithCurrentAttempt];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == kYT18PlayerItemStatusCtx && object == self.currentItem) {
        AVPlayerItemStatus st = self.currentItem.status;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (object != self.currentItem) return;
            if (st == AVPlayerItemStatusReadyToPlay) {
                [self.spinner stopAnimating];
                self.errorOverlay.hidden = YES;
                double d = CMTimeGetSeconds(self.currentItem.duration);
                if (isfinite(d) && d > 0.5) self.cachedDuration = d;
                if (self.isPlaying) {
                    [self.player play];
                    [self scheduleAutoHideOverlay];
                }
                [self updateNowPlayingInfo];
            } else if (st == AVPlayerItemStatusFailed) {
                self.currentServerAttempt++;
                [self startStreamWithCurrentAttempt];
            }
        });
    } else if (context == kYT18PlayerItemBufferCtx && object == self.currentItem) {
        NSArray *ranges = self.currentItem.loadedTimeRanges;
        if (ranges.count > 0 && self.cachedDuration > 0.5) {
            CMTimeRange tr = [[ranges objectAtIndex:0] CMTimeRangeValue];
            double loadedEnd = CMTimeGetSeconds(tr.start) + CMTimeGetSeconds(tr.duration);
            if (isfinite(loadedEnd)) {
                float frac = (float)(loadedEnd / self.cachedDuration);
                dispatch_async(dispatch_get_main_queue(), ^{
                    self.scrubber.buffered = frac;
                });
            }
        }
    }
}

- (void)onItemFailed:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.currentServerAttempt++;
        [self startStreamWithCurrentAttempt];
    });
}

- (void)onItemFinished:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.isPlaying = NO;
        [self updatePlayPauseIcon];
        [self.delegate watchController:self didUpdatePlayingState:NO video:self.currentVideo];
        if ([YT18Config sharedConfig].autoplayEnabled && self.relatedVideos.count > 0) {
            YT18Video *nextVid = [self.relatedVideos objectAtIndex:0];
            [self playVideo:nextVid];
        } else {
            [self setOverlayVisibleAnimated:YES autoHide:NO];
        }
    });
}

- (void)updatePlaybackProgress:(CMTime)time {
    double cur = CMTimeGetSeconds(time);
    if (!isfinite(cur) || cur < 0.0) cur = 0.0;
    double dur = self.cachedDuration;
    if (self.currentItem) {
        double d = CMTimeGetSeconds(self.currentItem.duration);
        if (isfinite(d) && d > 0.5) {
            dur = d;
            self.cachedDuration = d;
        }
    }
    if (!self.scrubber.scrubbing && dur > 0.5) {
        self.scrubber.progress = (float)(cur / dur);
    }
    self.timeLabel.text = [NSString stringWithFormat:@"%@ / %@",
                           YT18FormatDuration((NSInteger)cur),
                           YT18FormatDuration((NSInteger)dur)];
}

- (void)updatePlayPauseIcon {
    UIImage *img = YT18DrawIcon(self.isPlaying ? YT18IconPause : YT18IconPlay, 26.0f, [UIColor whiteColor], YES);
    [self.playPauseBtn setImage:img forState:UIControlStateNormal];
}

- (void)updateNowPlayingInfo {
    if (!self.currentVideo) return;
    NSMutableDictionary *info = [NSMutableDictionary dictionary];
    [info setObject:(self.currentVideo.title ? self.currentVideo.title : @"YouTube") forKey:MPMediaItemPropertyTitle];
    [info setObject:(self.currentVideo.author ? self.currentVideo.author : @"YouTube") forKey:MPMediaItemPropertyArtist];
    if (self.cachedDuration > 0.5) {
        [info setObject:[NSNumber numberWithDouble:self.cachedDuration] forKey:MPMediaItemPropertyPlaybackDuration];
    }
    double elapsed = self.player ? CMTimeGetSeconds([self.player currentTime]) : 0.0;
    if (!isfinite(elapsed) || elapsed < 0.0) elapsed = 0.0;
    [info setObject:[NSNumber numberWithDouble:elapsed] forKey:MPNowPlayingInfoPropertyElapsedPlaybackTime];
    [info setObject:[NSNumber numberWithFloat:(self.isPlaying ? 1.0f : 0.0f)] forKey:MPNowPlayingInfoPropertyPlaybackRate];

    UIImage *thumb = [[YT18ImageCache sharedCache] cachedImageForURL:self.currentVideo.thumbnailURL];
    if (thumb) {
        MPMediaItemArtwork *art = [[MPMediaItemArtwork alloc] initWithImage:thumb];
        if (art) [info setObject:art forKey:MPMediaItemPropertyArtwork];
    }
    [MPNowPlayingInfoCenter defaultCenter].nowPlayingInfo = info;
}

// ============================================================================
// Background Audio & Remote Controls (Lock Screen + Control Center!)
// ============================================================================
- (void)detachPlayerForBackground {
    if (!self.player) return;
    if ([YT18Config sharedConfig].backgroundAudioEnabled) {
        self.detachedForBackground = YES;
        [self.playerView playerLayer].player = nil;
        [self updateNowPlayingInfo];
    } else {
        [self.player pause];
        self.isPlaying = NO;
        [self updatePlayPauseIcon];
        [self updateNowPlayingInfo];
    }
}

- (void)reattachPlayerForForeground {
    if (self.detachedForBackground) {
        self.detachedForBackground = NO;
        if (self.player) {
            [self.playerView playerLayer].player = self.player;
        }
    }
}

- (void)handleRemoteControlEvent:(UIEvent *)event {
    if (!self.player) return;
    switch (event.subtype) {
        case UIEventSubtypeRemoteControlPlay:
            [self.player play];
            self.isPlaying = YES;
            [self updatePlayPauseIcon];
            [self updateNowPlayingInfo];
            [self.delegate watchController:self didUpdatePlayingState:YES video:self.currentVideo];
            break;
        case UIEventSubtypeRemoteControlPause:
            [self.player pause];
            self.isPlaying = NO;
            [self updatePlayPauseIcon];
            [self updateNowPlayingInfo];
            [self.delegate watchController:self didUpdatePlayingState:NO video:self.currentVideo];
            break;
        case UIEventSubtypeRemoteControlTogglePlayPause:
            [self togglePlayPause];
            break;
        case UIEventSubtypeRemoteControlNextTrack:
            if (self.relatedVideos.count > 0) {
                [self playVideo:[self.relatedVideos objectAtIndex:0]];
            }
            break;
        case UIEventSubtypeRemoteControlPreviousTrack:
            [self seekToSeconds:0.0];
            break;
        default:
            break;
    }
}

// ============================================================================
// Player Controls & Gestures
// ============================================================================
- (void)togglePlayPause {
    if (!self.player) return;
    if (self.isPlaying) {
        [self.player pause];
        self.isPlaying = NO;
        [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(autoHideOverlay) object:nil];
    } else {
        [self.player play];
        self.isPlaying = YES;
        [self scheduleAutoHideOverlay];
    }
    [self updatePlayPauseIcon];
    [self updateNowPlayingInfo];
    [self.delegate watchController:self didUpdatePlayingState:self.isPlaying video:self.currentVideo];
}

- (void)seekToSeconds:(double)target {
    if (!self.player) return;
    if (target < 0.0) target = 0.0;
    if (self.cachedDuration > 1.0 && target > self.cachedDuration - 0.5) {
        target = self.cachedDuration - 0.5;
    }
    CMTime cm = CMTimeMakeWithSeconds(target, 600);
    [self.player seekToTime:cm toleranceBefore:kCMTimeZero toleranceAfter:kCMTimeZero];
    [self updateNowPlayingInfo];
}

- (void)seekRelativeSeconds:(double)delta toast:(NSString *)text {
    if (!self.player) return;
    double cur = CMTimeGetSeconds([self.player currentTime]);
    if (!isfinite(cur)) cur = 0.0;
    [self seekToSeconds:cur + delta];

    CGRect pb = self.playerContainer.bounds;
    self.seekToastLabel.text = text;
    CGFloat tw = 110.0f;
    CGFloat tx = (delta < 0.0) ? (pb.size.width * 0.25f - tw * 0.5f) : (pb.size.width * 0.75f - tw * 0.5f);
    self.seekToastLabel.frame = CGRectMake(tx, pb.size.height * 0.5f - 14.0f, tw, 28.0f);
    self.seekToastLabel.alpha = 1.0f;
    [UIView animateWithDuration:0.55 delay:0.35 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.seekToastLabel.alpha = 0.0f;
    } completion:nil];
}

- (void)onPlayPauseTapped { [self togglePlayPause]; }
- (void)onRewind10 { [self seekRelativeSeconds:-10.0 toast:@"\u00ab 10 gi\u00e2y"]; [self scheduleAutoHideOverlay]; }
- (void)onForward10 { [self seekRelativeSeconds:10.0 toast:@"10 gi\u00e2y \u00bb"]; [self scheduleAutoHideOverlay]; }

- (void)onVideoSingleTap:(UITapGestureRecognizer *)gr {
    if (!self.errorOverlay.hidden) return;
    [self setOverlayVisibleAnimated:!self.overlayVisible autoHide:(!self.overlayVisible && self.isPlaying)];
}

- (void)onVideoDoubleTap:(UITapGestureRecognizer *)gr {
    if (!self.errorOverlay.hidden) return;
    CGPoint pt = [gr locationInView:self.playerContainer];
    CGFloat w = self.playerContainer.bounds.size.width;
    if (pt.x < w * 0.42f) {
        [self seekRelativeSeconds:-10.0 toast:@"\u00ab 10 gi\u00e2y"];
    } else if (pt.x > w * 0.58f) {
        [self seekRelativeSeconds:10.0 toast:@"10 gi\u00e2y \u00bb"];
    } else {
        [self togglePlayPause];
    }
}

- (void)setOverlayVisibleAnimated:(BOOL)visible autoHide:(BOOL)autoHide {
    self.overlayVisible = visible;
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(autoHideOverlay) object:nil];
    [UIView animateWithDuration:0.20 animations:^{
        self.overlayView.alpha = visible ? 1.0f : 0.0f;
    }];
    if (visible && autoHide) {
        [self scheduleAutoHideOverlay];
    }
}

- (void)scheduleAutoHideOverlay {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(autoHideOverlay) object:nil];
    if (self.isPlaying && !self.scrubber.scrubbing) {
        [self performSelector:@selector(autoHideOverlay) withObject:nil afterDelay:3.5];
    }
}

- (void)autoHideOverlay {
    if (self.isPlaying && !self.scrubber.scrubbing) {
        [self setOverlayVisibleAnimated:NO autoHide:NO];
    }
}

- (void)onScrubberChanged:(YT18ScrubSlider *)s {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(autoHideOverlay) object:nil];
    double target = (double)s.progress * self.cachedDuration;
    self.timeLabel.text = [NSString stringWithFormat:@"%@ / %@",
                           YT18FormatDuration((NSInteger)target),
                           YT18FormatDuration((NSInteger)self.cachedDuration)];
}

- (void)onScrubberEnded:(YT18ScrubSlider *)s {
    double target = (double)s.progress * self.cachedDuration;
    [self seekToSeconds:target];
    [self scheduleAutoHideOverlay];
}

- (void)onMinimizeTapped {
    if (self.manualFullscreen) {
        [self exitFullscreenIfNeeded];
        return;
    }
    [self.delegate watchControllerDidRequestMinimize:self];
}

- (void)onFullscreenTapped {
    self.manualFullscreen = !self.manualFullscreen;
    [UIView animateWithDuration:0.24 animations:^{
        [self layoutPlayerAndTable];
    }];
    [self scheduleAutoHideOverlay];
}

- (void)onCycleServerTapped {
    if (!self.currentVideo || self.serverFallbackList.count == 0) return;
    self.currentServerAttempt++;
    if (self.currentServerAttempt >= self.serverFallbackList.count) self.currentServerAttempt = 0;
    [self startStreamWithCurrentAttempt];
}

- (void)onToggleDescription {
    if (self.currentVideo.descriptionText.length == 0) return;
    self.descExpanded = !self.descExpanded;
    [self layoutWatchHeader];
}

- (void)onToggleSaveVideo {
    if (!self.currentVideo) return;
    [[YT18LibraryStore sharedStore] toggleSavedVideo:self.currentVideo];
    [self refreshActionPills];
}

- (void)onToggleAutoplay {
    YT18Config *cfg = [YT18Config sharedConfig];
    cfg.autoplayEnabled = !cfg.autoplayEnabled;
    [cfg save];
    [self refreshActionPills];
}

- (void)onCopyLink {
    if (!self.currentVideo) return;
    NSString *link = [NSString stringWithFormat:@"https://youtu.be/%@", self.currentVideo.videoId];
    [UIPasteboard generalPasteboard].string = link;
    [self.sharePillBtn setTitle:@"\u0110\u00e3 sao ch\u00e9p!" forState:UIControlStateNormal];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self.sharePillBtn setTitle:@"Sao ch\u00e9p link" forState:UIControlStateNormal];
    });
}

// ============================================================================
// Related Videos UITableView
// ============================================================================
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.relatedVideos.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"YT18RelCell";
    YT18RelatedCell *cell = (YT18RelatedCell *)[tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) cell = [[YT18RelatedCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];
    if (indexPath.row < (NSInteger)self.relatedVideos.count) {
        [cell configureWithVideo:[self.relatedVideos objectAtIndex:(NSUInteger)indexPath.row]];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row < (NSInteger)self.relatedVideos.count) {
        YT18Video *v = [self.relatedVideos objectAtIndex:(NSUInteger)indexPath.row];
        [self playVideo:v];
        [self.tableView setContentOffset:CGPointZero animated:YES];
    }
}

@end
