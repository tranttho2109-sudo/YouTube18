#import "YT18AppDelegate.h"
#import "YT18Model.h"
#import "YT18UIHelpers.h"
#import "YT18WatchViewController.h"
#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>

@protocol YT18VideoSelectionDelegate <NSObject>
- (void)didSelectVideoToPlay:(YT18Video *)video;
@optional
- (void)didRequestOpenSearchTab;
@end

// ============================================================================
// Authentic YouTube iOS 18 Full-Width Feed Card Cell
// ============================================================================
@interface YT18FeedCell : UITableViewCell
@property (nonatomic, strong) UIImageView *thumbView;
@property (nonatomic, strong) UILabel *durationBadge;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, copy) NSString *boundURL;
- (void)configureWithVideo:(YT18Video *)video;
@end

@implementation YT18FeedCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        self.thumbView = [[UIImageView alloc] initWithFrame:CGRectZero];
        self.thumbView.contentMode = UIViewContentModeScaleAspectFill;
        self.thumbView.clipsToBounds = YES;
        self.thumbView.backgroundColor = [UIColor colorWithWhite:0.15f alpha:1.0f];
        [self.contentView addSubview:self.thumbView];

        self.durationBadge = [[UILabel alloc] initWithFrame:CGRectZero];
        self.durationBadge.font = [UIFont boldSystemFontOfSize:10.5f];
        self.durationBadge.textColor = [UIColor whiteColor];
        self.durationBadge.textAlignment = NSTextAlignmentCenter;
        self.durationBadge.layer.cornerRadius = 4.0f;
        self.durationBadge.clipsToBounds = YES;
        [self.thumbView addSubview:self.durationBadge];

        self.avatarView = [[UIImageView alloc] initWithFrame:CGRectZero];
        self.avatarView.layer.cornerRadius = 18.0f;
        self.avatarView.clipsToBounds = YES;
        [self.contentView addSubview:self.avatarView];

        self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        self.titleLabel.font = [UIFont boldSystemFontOfSize:14.0f];
        self.titleLabel.numberOfLines = 2;
        self.titleLabel.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:self.titleLabel];

        self.metaLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        self.metaLabel.font = [UIFont systemFontOfSize:12.0f];
        self.metaLabel.numberOfLines = 1;
        self.metaLabel.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:self.metaLabel];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat th = roundf(w * 9.0f / 16.0f);
    self.thumbView.frame = CGRectMake(0.0f, 0.0f, w, th);

    CGSize ds = [self.durationBadge.text sizeWithFont:self.durationBadge.font];
    CGFloat dw = ds.width + 10.0f;
    self.durationBadge.frame = CGRectMake(w - dw - 8.0f, th - 19.0f - 8.0f, dw, 19.0f);

    CGFloat infoY = th + 10.0f;
    self.avatarView.frame = CGRectMake(12.0f, infoY + 1.0f, 36.0f, 36.0f);
    CGFloat tx = 58.0f;
    CGFloat tw = MAX(80.0f, w - tx - 12.0f);
    CGSize ts = [self.titleLabel.text sizeWithFont:self.titleLabel.font
                                 constrainedToSize:CGSizeMake(tw, 36.0f)
                                     lineBreakMode:NSLineBreakByTruncatingTail];
    CGFloat titleH = MAX(18.0f, ceilf(ts.height));
    self.titleLabel.frame = CGRectMake(tx, infoY, tw, titleH);
    self.metaLabel.frame = CGRectMake(tx, infoY + titleH + 3.0f, tw, 16.0f);
}

- (void)configureWithVideo:(YT18Video *)video {
    self.backgroundColor = YT18BgColor();
    self.contentView.backgroundColor = YT18BgColor();
    self.titleLabel.textColor = YT18TextPrimaryColor();
    self.metaLabel.textColor = YT18TextSecondaryColor();

    self.titleLabel.text = video.title;
    self.metaLabel.text = YT18FormatMetadataLine(video.author, video.viewCount, video.publishedDate);
    self.avatarView.image = YT18ChannelAvatarImage(video.author, 36.0f);
    self.durationBadge.text = YT18FormatDuration(video.durationSeconds);
    self.durationBadge.backgroundColor = (video.durationSeconds <= 0)
        ? YT18RedColor()
        : [UIColor colorWithWhite:0.0f alpha:0.80f];

    self.boundURL = video.thumbnailURL;
    UIImage *cached = [[YT18ImageCache sharedCache] cachedImageForURL:video.thumbnailURL];
    self.thumbView.image = cached;
    if (!cached && video.thumbnailURL.length > 0) {
        NSString *expected = [video.thumbnailURL copy];
        __weak YT18FeedCell *weakSelf = self;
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
// Compact Video Cell (Library: History & Saved)
// ============================================================================
@interface YT18CompactCell : UITableViewCell
@property (nonatomic, strong) UIImageView *thumbView;
@property (nonatomic, strong) UILabel *durationBadge;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, copy) NSString *boundURL;
- (void)configureWithVideo:(YT18Video *)video;
@end

@implementation YT18CompactCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.thumbView = [[UIImageView alloc] initWithFrame:CGRectZero];
        self.thumbView.contentMode = UIViewContentModeScaleAspectFill;
        self.thumbView.clipsToBounds = YES;
        self.thumbView.layer.cornerRadius = 7.0f;
        self.thumbView.backgroundColor = [UIColor colorWithWhite:0.15f alpha:1.0f];
        [self.contentView addSubview:self.thumbView];

        self.durationBadge = [[UILabel alloc] initWithFrame:CGRectZero];
        self.durationBadge.font = [UIFont boldSystemFontOfSize:9.5f];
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
    self.thumbView.frame = CGRectMake(12.0f, 8.0f, 124.0f, 70.0f);
    CGSize ds = [self.durationBadge.text sizeWithFont:self.durationBadge.font];
    CGFloat dw = ds.width + 8.0f;
    self.durationBadge.frame = CGRectMake(124.0f - dw - 5.0f, 70.0f - 16.0f - 4.0f, dw, 15.0f);

    CGFloat tx = 146.0f;
    CGFloat tw = MAX(60.0f, w - tx - 12.0f);
    self.titleLabel.frame = CGRectMake(tx, 8.0f, tw, 34.0f);
    self.metaLabel.frame = CGRectMake(tx, 44.0f, tw, 30.0f);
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
        __weak YT18CompactCell *weakSelf = self;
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
// TAB 1: Home Feed (YouTube Header + Category Chips + Pull-to-Refresh)
// ============================================================================
@interface YT18HomeViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, weak) id<YT18VideoSelectionDelegate> selectionDelegate;
@property (nonatomic, strong) UIView *topBar;
@property (nonatomic, strong) UIImageView *logoImgView;
@property (nonatomic, strong) UILabel *wordmarkLabel;
@property (nonatomic, strong) UIButton *searchShortcutBtn;
@property (nonatomic, strong) UIView *topSep;
@property (nonatomic, strong) UIScrollView *chipsScroll;
@property (nonatomic, strong) NSArray *chipTitles;
@property (nonatomic, strong) NSArray *chipQueries;
@property (nonatomic, strong) NSMutableArray *chipButtons;
@property (nonatomic, assign) NSInteger selectedChipIndex;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIRefreshControl *refreshCtrl;
@property (nonatomic, strong) UIActivityIndicatorView *loadingSpinner;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *retryBtn;
@property (nonatomic, strong) NSArray *videos;
@property (nonatomic, assign) NSUInteger requestToken;
- (void)applyTheme;
- (void)reloadFeed;
@end

@implementation YT18HomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.videos = [NSArray array];
    self.chipTitles = [NSArray arrayWithObjects:
        @"Th\u1ecbnh h\u00e0nh",
        @"Nh\u1ea1c Vi\u1ec7t",
        @"\u00c2m nh\u1ea1c",
        @"Lofi Chill",
        @"Gaming",
        @"Phim",
        @"C\u00f4ng ngh\u1ec7",
        @"Tin t\u1ee9c",
        nil];
    self.chipQueries = [NSArray arrayWithObjects:
        @"",
        @"nhac tre viet nam",
        @"official music video",
        @"lofi chill beats",
        @"gameplay review",
        @"review phim hay",
        @"apple iphone review",
        @"tin tuc thoi su",
        nil];
    self.selectedChipIndex = 0;

    self.topBar = [[UIView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.topBar];

    self.logoImgView = [[UIImageView alloc] initWithImage:YT18LogoBadgeImage(21.0f)];
    [self.topBar addSubview:self.logoImgView];

    self.wordmarkLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.wordmarkLabel.font = [UIFont fontWithName:@"HelveticaNeue-CondensedBold" size:20.0f];
    if (!self.wordmarkLabel.font) self.wordmarkLabel.font = [UIFont boldSystemFontOfSize:19.0f];
    self.wordmarkLabel.text = @"YouTube";
    self.wordmarkLabel.backgroundColor = [UIColor clearColor];
    [self.topBar addSubview:self.wordmarkLabel];

    self.searchShortcutBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.searchShortcutBtn addTarget:self action:@selector(onSearchShortcut) forControlEvents:UIControlEventTouchUpInside];
    [self.topBar addSubview:self.searchShortcutBtn];

    self.topSep = [[UIView alloc] initWithFrame:CGRectZero];
    [self.topBar addSubview:self.topSep];

    self.chipsScroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.chipsScroll.showsHorizontalScrollIndicator = NO;
    [self.view addSubview:self.chipsScroll];

    self.chipButtons = [NSMutableArray array];
    for (NSUInteger i = 0; i < self.chipTitles.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.tag = (NSInteger)i;
        b.layer.cornerRadius = 8.0f;
        b.titleLabel.font = [UIFont boldSystemFontOfSize:12.5f];
        [b setTitle:[self.chipTitles objectAtIndex:i] forState:UIControlStateNormal];
        [b addTarget:self action:@selector(onChipTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.chipsScroll addSubview:b];
        [self.chipButtons addObject:b];
    }

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.view addSubview:self.tableView];

    self.refreshCtrl = [[UIRefreshControl alloc] init];
    [self.refreshCtrl addTarget:self action:@selector(reloadFeed) forControlEvents:UIControlEventValueChanged];
    [self.tableView addSubview:self.refreshCtrl];

    self.loadingSpinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
    self.loadingSpinner.hidesWhenStopped = YES;
    [self.view addSubview:self.loadingSpinner];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.font = [UIFont systemFontOfSize:13.0f];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.numberOfLines = 2;
    self.statusLabel.backgroundColor = [UIColor clearColor];
    self.statusLabel.hidden = YES;
    [self.view addSubview:self.statusLabel];

    self.retryBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.retryBtn.backgroundColor = YT18RedColor();
    self.retryBtn.layer.cornerRadius = 16.0f;
    self.retryBtn.titleLabel.font = [UIFont boldSystemFontOfSize:13.0f];
    [self.retryBtn setTitle:@"Th\u1eed t\u1ea3i l\u1ea1i" forState:UIControlStateNormal];
    [self.retryBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [self.retryBtn addTarget:self action:@selector(reloadFeed) forControlEvents:UIControlEventTouchUpInside];
    self.retryBtn.hidden = YES;
    [self.view addSubview:self.retryBtn];

    [self applyTheme];
    [self reloadFeed];
}

- (void)applyTheme {
    self.view.backgroundColor = YT18BgColor();
    self.topBar.backgroundColor = YT18BgColor();
    self.wordmarkLabel.textColor = YT18TextPrimaryColor();
    self.topSep.backgroundColor = YT18SeparatorColor();
    self.chipsScroll.backgroundColor = YT18BgColor();
    self.tableView.backgroundColor = YT18BgColor();
    self.statusLabel.textColor = YT18TextSecondaryColor();
    self.loadingSpinner.activityIndicatorViewStyle = [YT18Config sharedConfig].darkModeEnabled
        ? UIActivityIndicatorViewStyleWhite : UIActivityIndicatorViewStyleGray;
    [self.searchShortcutBtn setImage:YT18DrawIcon(YT18IconSearch, 21.0f, YT18TextPrimaryColor(), NO)
                            forState:UIControlStateNormal];
    [self updateChipStyles];
    [self.tableView reloadData];
}

- (void)updateChipStyles {
    for (UIButton *b in self.chipButtons) {
        BOOL sel = (b.tag == self.selectedChipIndex);
        b.backgroundColor = sel ? YT18ChipSelectedBgColor() : YT18ChipBgColor();
        [b setTitleColor:(sel ? YT18ChipSelectedTextColor() : YT18TextPrimaryColor()) forState:UIControlStateNormal];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.topBar.frame = CGRectMake(0.0f, 0.0f, w, 46.0f);
    self.logoImgView.frame = CGRectMake(14.0f, 12.5f, 30.0f, 21.0f);
    self.wordmarkLabel.frame = CGRectMake(49.0f, 11.0f, 120.0f, 24.0f);
    self.searchShortcutBtn.frame = CGRectMake(w - 46.0f, 4.0f, 40.0f, 38.0f);
    self.topSep.frame = CGRectMake(0.0f, 45.5f, w, 0.5f);

    self.chipsScroll.frame = CGRectMake(0.0f, 46.0f, w, 42.0f);
    CGFloat cx = 12.0f;
    for (UIButton *b in self.chipButtons) {
        CGSize ts = [[b titleForState:UIControlStateNormal] sizeWithFont:b.titleLabel.font];
        CGFloat bw = ceilf(ts.width) + 22.0f;
        b.frame = CGRectMake(cx, 6.0f, bw, 30.0f);
        cx += bw + 8.0f;
    }
    self.chipsScroll.contentSize = CGSizeMake(cx + 6.0f, 42.0f);

    self.tableView.frame = CGRectMake(0.0f, 88.0f, w, MAX(0.0f, h - 88.0f));
    self.loadingSpinner.center = CGPointMake(w * 0.5f, 88.0f + (h - 88.0f) * 0.42f);
    self.statusLabel.frame = CGRectMake(24.0f, self.loadingSpinner.center.y - 26.0f, w - 48.0f, 40.0f);
    self.retryBtn.frame = CGRectMake((w - 130.0f) * 0.5f, CGRectGetMaxY(self.statusLabel.frame) + 10.0f, 130.0f, 32.0f);
}

- (void)onSearchShortcut {
    if ([self.selectionDelegate respondsToSelector:@selector(didRequestOpenSearchTab)]) {
        [self.selectionDelegate didRequestOpenSearchTab];
    }
}

- (void)onChipTapped:(UIButton *)btn {
    if (self.selectedChipIndex == btn.tag && self.videos.count > 0) return;
    self.selectedChipIndex = btn.tag;
    [self updateChipStyles];
    [self.tableView setContentOffset:CGPointZero animated:NO];
    [self reloadFeed];
}

- (void)reloadFeed {
    self.requestToken++;
    NSUInteger token = self.requestToken;
    self.statusLabel.hidden = YES;
    self.retryBtn.hidden = YES;
    if (self.videos.count == 0) [self.loadingSpinner startAnimating];

    NSString *q = [self.chipQueries objectAtIndex:(NSUInteger)self.selectedChipIndex];
    __weak YT18HomeViewController *weakSelf = self;
    void (^done)(NSArray *, NSError *) = ^(NSArray *vids, NSError *err) {
        YT18HomeViewController *strongSelf = weakSelf;
        if (!strongSelf || strongSelf.requestToken != token) return;
        [strongSelf.loadingSpinner stopAnimating];
        [strongSelf.refreshCtrl endRefreshing];
        if (vids.count > 0) {
            strongSelf.videos = vids;
            strongSelf.statusLabel.hidden = YES;
            strongSelf.retryBtn.hidden = YES;
            [strongSelf.tableView reloadData];
        } else if (strongSelf.videos.count == 0) {
            strongSelf.statusLabel.text = err ? err.localizedDescription : @"Kh\u00f4ng c\u00f3 video n\u00e0o.";
            strongSelf.statusLabel.hidden = NO;
            strongSelf.retryBtn.hidden = NO;
        }
    };

    if (q.length == 0) {
        [[YT18APIClient sharedClient] fetchPopularWithCompletion:done];
    } else {
        [[YT18APIClient sharedClient] searchVideosWithQuery:q completion:done];
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.videos.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat w = tableView.bounds.size.width;
    if (w < 100.0f) w = 320.0f;
    return roundf(w * 9.0f / 16.0f) + 74.0f;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"YT18HomeCell";
    YT18FeedCell *cell = (YT18FeedCell *)[tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) cell = [[YT18FeedCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];
    if (indexPath.row < (NSInteger)self.videos.count) {
        [cell configureWithVideo:[self.videos objectAtIndex:(NSUInteger)indexPath.row]];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row < (NSInteger)self.videos.count) {
        [self.selectionDelegate didSelectVideoToPlay:[self.videos objectAtIndex:(NSUInteger)indexPath.row]];
    }
}

@end

// ============================================================================
// TAB 2: Search + Persistent Recent Searches
// ============================================================================
@interface YT18SearchViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, weak) id<YT18VideoSelectionDelegate> selectionDelegate;
@property (nonatomic, strong) UIView *searchBarWrap;
@property (nonatomic, strong) UIView *pillBg;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UIButton *goBtn;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) NSArray *results;
@property (nonatomic, assign) BOOL showingResults;
@property (nonatomic, assign) NSUInteger reqToken;
- (void)applyTheme;
- (void)focusSearchInput;
@end

@implementation YT18SearchViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.results = [NSArray array];
    self.showingResults = NO;

    self.searchBarWrap = [[UIView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.searchBarWrap];

    self.pillBg = [[UIView alloc] initWithFrame:CGRectZero];
    self.pillBg.layer.cornerRadius = 17.0f;
    [self.searchBarWrap addSubview:self.pillBg];

    self.searchField = [[UITextField alloc] initWithFrame:CGRectZero];
    self.searchField.delegate = self;
    self.searchField.font = [UIFont systemFontOfSize:14.0f];
    self.searchField.placeholder = @"T\u00ecm ki\u1ebfm tr\u00ean YouTube...";
    self.searchField.returnKeyType = UIReturnKeySearch;
    self.searchField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.searchField.autocorrectionType = UITextAutocorrectionTypeNo;
    [self.searchField addTarget:self action:@selector(onFieldEdited) forControlEvents:UIControlEventEditingChanged];
    [self.pillBg addSubview:self.searchField];

    self.goBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.goBtn addTarget:self action:@selector(onSearchBtnTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.searchBarWrap addSubview:self.goBtn];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.view addSubview:self.tableView];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
    self.spinner.hidesWhenStopped = YES;
    [self.view addSubview:self.spinner];

    self.emptyLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.emptyLabel.font = [UIFont systemFontOfSize:13.0f];
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.backgroundColor = [UIColor clearColor];
    self.emptyLabel.hidden = YES;
    [self.view addSubview:self.emptyLabel];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onLibraryChanged)
                                                 name:YT18LibraryDidChangeNotification object:nil];
    [self applyTheme];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    self.view.backgroundColor = YT18BgColor();
    self.searchBarWrap.backgroundColor = YT18BgColor();
    self.pillBg.backgroundColor = YT18ChipBgColor();
    self.searchField.textColor = YT18TextPrimaryColor();
    self.tableView.backgroundColor = YT18BgColor();
    self.emptyLabel.textColor = YT18TextSecondaryColor();
    self.spinner.activityIndicatorViewStyle = [YT18Config sharedConfig].darkModeEnabled
        ? UIActivityIndicatorViewStyleWhite : UIActivityIndicatorViewStyleGray;
    [self.goBtn setImage:YT18DrawIcon(YT18IconSearch, 20.0f, YT18TextPrimaryColor(), NO) forState:UIControlStateNormal];
    [self.tableView reloadData];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.searchBarWrap.frame = CGRectMake(0.0f, 0.0f, w, 50.0f);
    self.pillBg.frame = CGRectMake(12.0f, 8.0f, w - 58.0f, 34.0f);
    self.searchField.frame = CGRectMake(14.0f, 0.0f, self.pillBg.bounds.size.width - 20.0f, 34.0f);
    self.goBtn.frame = CGRectMake(w - 44.0f, 6.0f, 38.0f, 38.0f);
    self.tableView.frame = CGRectMake(0.0f, 50.0f, w, MAX(0.0f, h - 50.0f));
    self.spinner.center = CGPointMake(w * 0.5f, 50.0f + (h - 50.0f) * 0.35f);
    self.emptyLabel.frame = CGRectMake(24.0f, self.spinner.center.y - 16.0f, w - 48.0f, 32.0f);
}

- (void)focusSearchInput {
    [self.searchField becomeFirstResponder];
}

- (void)onLibraryChanged {
    if (!self.showingResults) [self.tableView reloadData];
}

- (void)onFieldEdited {
    if (self.searchField.text.length == 0) {
        self.showingResults = NO;
        self.emptyLabel.hidden = YES;
        [self.spinner stopAnimating];
        [self.tableView reloadData];
    }
}

- (void)onSearchBtnTapped {
    [self runSearchWithQuery:self.searchField.text];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self runSearchWithQuery:textField.text];
    return YES;
}

- (void)runSearchWithQuery:(NSString *)q {
    NSString *trimmed = [q stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) return;
    [self.searchField resignFirstResponder];
    self.searchField.text = trimmed;
    [[YT18LibraryStore sharedStore] addRecentSearch:trimmed];

    self.showingResults = YES;
    self.results = [NSArray array];
    self.emptyLabel.hidden = YES;
    [self.tableView reloadData];
    [self.spinner startAnimating];

    self.reqToken++;
    NSUInteger token = self.reqToken;
    __weak YT18SearchViewController *weakSelf = self;
    [[YT18APIClient sharedClient] searchVideosWithQuery:trimmed completion:^(NSArray *videos, NSError *error) {
        YT18SearchViewController *strongSelf = weakSelf;
        if (!strongSelf || strongSelf.reqToken != token) return;
        [strongSelf.spinner stopAnimating];
        strongSelf.results = videos ? videos : [NSArray array];
        strongSelf.emptyLabel.hidden = (strongSelf.results.count > 0);
        strongSelf.emptyLabel.text = error ? error.localizedDescription : @"Kh\u00f4ng t\u00ecm th\u1ea5y video ph\u00f9 h\u1ee3p.";
        [strongSelf.tableView reloadData];
    }];
}

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
    [self.searchField resignFirstResponder];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (self.showingResults) return (NSInteger)self.results.count;
    return (NSInteger)[[YT18LibraryStore sharedStore] recentSearches].count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.showingResults) {
        CGFloat w = tableView.bounds.size.width;
        if (w < 100.0f) w = 320.0f;
        return roundf(w * 9.0f / 16.0f) + 74.0f;
    }
    return 44.0f;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.showingResults) {
        static NSString *cid = @"YT18SrchCell";
        YT18FeedCell *cell = (YT18FeedCell *)[tableView dequeueReusableCellWithIdentifier:cid];
        if (!cell) cell = [[YT18FeedCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];
        if (indexPath.row < (NSInteger)self.results.count) {
            [cell configureWithVideo:[self.results objectAtIndex:(NSUInteger)indexPath.row]];
        }
        return cell;
    }
    static NSString *hid = @"YT18RecSearchCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:hid];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:hid];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    cell.backgroundColor = YT18BgColor();
    cell.contentView.backgroundColor = YT18BgColor();
    cell.textLabel.textColor = YT18TextPrimaryColor();
    cell.textLabel.font = [UIFont systemFontOfSize:14.0f];
    cell.imageView.image = YT18DrawIcon(YT18IconSearch, 16.0f, YT18TextSecondaryColor(), NO);
    NSArray *rec = [[YT18LibraryStore sharedStore] recentSearches];
    if (indexPath.row < (NSInteger)rec.count) {
        cell.textLabel.text = [rec objectAtIndex:(NSUInteger)indexPath.row];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.showingResults) {
        if (indexPath.row < (NSInteger)self.results.count) {
            [self.selectionDelegate didSelectVideoToPlay:[self.results objectAtIndex:(NSUInteger)indexPath.row]];
        }
    } else {
        NSArray *rec = [[YT18LibraryStore sharedStore] recentSearches];
        if (indexPath.row < (NSInteger)rec.count) {
            [self runSearchWithQuery:[rec objectAtIndex:(NSUInteger)indexPath.row]];
        }
    }
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
    return !self.showingResults;
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete && !self.showingResults) {
        [[YT18LibraryStore sharedStore] removeRecentSearchAtIndex:(NSUInteger)indexPath.row];
    }
}

@end

// ============================================================================
// TAB 3: Library (Watch History + Saved Videos)
// ============================================================================
@interface YT18LibraryViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, weak) id<YT18VideoSelectionDelegate> selectionDelegate;
@property (nonatomic, strong) UIView *topBar;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *clearBtn;
@property (nonatomic, strong) UIButton *historyTabBtn;
@property (nonatomic, strong) UIButton *savedTabBtn;
@property (nonatomic, assign) NSInteger mode; // 0=History, 1=Saved
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UILabel *emptyLabel;
- (void)applyTheme;
@end

@implementation YT18LibraryViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.mode = 0;

    self.topBar = [[UIView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.topBar];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.titleLabel.font = [UIFont boldSystemFontOfSize:18.0f];
    self.titleLabel.text = @"Th\u01b0 vi\u1ec7n";
    self.titleLabel.backgroundColor = [UIColor clearColor];
    [self.topBar addSubview:self.titleLabel];

    self.clearBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.clearBtn.titleLabel.font = [UIFont systemFontOfSize:13.0f];
    [self.clearBtn setTitle:@"X\u00f3a l\u1ecbch s\u1eed" forState:UIControlStateNormal];
    [self.clearBtn setTitleColor:YT18RedColor() forState:UIControlStateNormal];
    [self.clearBtn addTarget:self action:@selector(onClearHistory) forControlEvents:UIControlEventTouchUpInside];
    [self.topBar addSubview:self.clearBtn];

    self.historyTabBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.historyTabBtn.layer.cornerRadius = 8.0f;
    self.historyTabBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.5f];
    [self.historyTabBtn setTitle:@"L\u1ecbch s\u1eed xem" forState:UIControlStateNormal];
    [self.historyTabBtn addTarget:self action:@selector(onSelectHistory) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.historyTabBtn];

    self.savedTabBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.savedTabBtn.layer.cornerRadius = 8.0f;
    self.savedTabBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.5f];
    [self.savedTabBtn setTitle:@"Video \u0111\u00e3 l\u01b0u" forState:UIControlStateNormal];
    [self.savedTabBtn addTarget:self action:@selector(onSelectSaved) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.savedTabBtn];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 86.0f;
    [self.view addSubview:self.tableView];

    self.emptyLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.emptyLabel.font = [UIFont systemFontOfSize:13.0f];
    self.emptyLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyLabel.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.emptyLabel];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadList)
                                                 name:YT18LibraryDidChangeNotification object:nil];
    [self applyTheme];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)applyTheme {
    self.view.backgroundColor = YT18BgColor();
    self.topBar.backgroundColor = YT18BgColor();
    self.titleLabel.textColor = YT18TextPrimaryColor();
    self.tableView.backgroundColor = YT18BgColor();
    self.emptyLabel.textColor = YT18TextSecondaryColor();
    [self updateModeButtons];
    [self reloadList];
}

- (void)updateModeButtons {
    BOOL hSel = (self.mode == 0);
    self.historyTabBtn.backgroundColor = hSel ? YT18ChipSelectedBgColor() : YT18ChipBgColor();
    [self.historyTabBtn setTitleColor:(hSel ? YT18ChipSelectedTextColor() : YT18TextPrimaryColor()) forState:UIControlStateNormal];
    self.savedTabBtn.backgroundColor = (!hSel) ? YT18ChipSelectedBgColor() : YT18ChipBgColor();
    [self.savedTabBtn setTitleColor:((!hSel) ? YT18ChipSelectedTextColor() : YT18TextPrimaryColor()) forState:UIControlStateNormal];
    self.clearBtn.hidden = !hSel;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.topBar.frame = CGRectMake(0.0f, 0.0f, w, 46.0f);
    self.titleLabel.frame = CGRectMake(14.0f, 11.0f, 160.0f, 24.0f);
    self.clearBtn.frame = CGRectMake(w - 102.0f, 8.0f, 90.0f, 30.0f);

    CGFloat btnW = floorf((w - 34.0f) * 0.5f);
    self.historyTabBtn.frame = CGRectMake(12.0f, 50.0f, btnW, 32.0f);
    self.savedTabBtn.frame = CGRectMake(22.0f + btnW, 50.0f, btnW, 32.0f);
    self.tableView.frame = CGRectMake(0.0f, 90.0f, w, MAX(0.0f, h - 90.0f));
    self.emptyLabel.frame = CGRectMake(24.0f, 90.0f + (h - 90.0f) * 0.38f, w - 48.0f, 36.0f);
}

- (NSArray *)activeItems {
    return (self.mode == 0)
        ? [[YT18LibraryStore sharedStore] watchHistory]
        : [[YT18LibraryStore sharedStore] savedVideos];
}

- (void)reloadList {
    NSArray *items = [self activeItems];
    self.emptyLabel.hidden = (items.count > 0);
    self.emptyLabel.text = (self.mode == 0)
        ? @"Ch\u01b0a c\u00f3 video n\u00e0o trong l\u1ecbch s\u1eed xem."
        : @"Ch\u01b0a l\u01b0u video n\u00e0o. Nh\u1ea5n n\u00fat L\u01b0u khi xem video.";
    [self.tableView reloadData];
}

- (void)onSelectHistory { self.mode = 0; [self updateModeButtons]; [self reloadList]; }
- (void)onSelectSaved   { self.mode = 1; [self updateModeButtons]; [self reloadList]; }
- (void)onClearHistory  { [[YT18LibraryStore sharedStore] clearWatchHistory]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)[self activeItems].count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"YT18LibCell";
    YT18CompactCell *cell = (YT18CompactCell *)[tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) cell = [[YT18CompactCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];
    NSArray *items = [self activeItems];
    if (indexPath.row < (NSInteger)items.count) {
        [cell configureWithVideo:[items objectAtIndex:(NSUInteger)indexPath.row]];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSArray *items = [self activeItems];
    if (indexPath.row < (NSInteger)items.count) {
        [self.selectionDelegate didSelectVideoToPlay:[items objectAtIndex:(NSUInteger)indexPath.row]];
    }
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
    return (self.mode == 1);
}

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete && self.mode == 1) {
        NSArray *items = [self activeItems];
        if (indexPath.row < (NSInteger)items.count) {
            [[YT18LibraryStore sharedStore] toggleSavedVideo:[items objectAtIndex:(NSUInteger)indexPath.row]];
        }
    }
}

@end

// ============================================================================
// TAB 4: Settings (TubeRepair Servers, Background Audio, Dark/Light Theme)
// ============================================================================
@interface YT18SettingsViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) UIView *topBar;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIAlertView *customURLAlert;
- (void)applyTheme;
@end

@implementation YT18SettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.topBar = [[UIView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.topBar];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.titleLabel.font = [UIFont boldSystemFontOfSize:18.0f];
    self.titleLabel.text = @"C\u00e0i \u0111\u1eb7t YouTube18";
    self.titleLabel.backgroundColor = [UIColor clearColor];
    [self.topBar addSubview:self.titleLabel];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.rowHeight = 48.0f;
    [self.view addSubview:self.tableView];

    [self applyTheme];
}

- (void)applyTheme {
    self.view.backgroundColor = YT18BgColor();
    self.topBar.backgroundColor = YT18BgColor();
    self.titleLabel.textColor = YT18TextPrimaryColor();
    self.tableView.backgroundColor = YT18BgColor();
    self.tableView.separatorColor = YT18SeparatorColor();
    [self.tableView reloadData];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    self.topBar.frame = CGRectMake(0.0f, 0.0f, w, 46.0f);
    self.titleLabel.frame = CGRectMake(14.0f, 11.0f, w - 28.0f, 24.0f);
    self.tableView.frame = CGRectMake(0.0f, 46.0f, w, MAX(0.0f, h - 46.0f));
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return (NSInteger)[[YT18Config sharedConfig] presetServerNames].count;
    if (section == 1) return 3;
    return 3;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 30.0f;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *v = [[UIView alloc] initWithFrame:CGRectMake(0.0f, 0.0f, tableView.bounds.size.width, 30.0f)];
    v.backgroundColor = YT18SurfaceColor();
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(14.0f, 5.0f, tableView.bounds.size.width - 28.0f, 20.0f)];
    l.font = [UIFont boldSystemFontOfSize:11.5f];
    l.textColor = YT18TextSecondaryColor();
    l.backgroundColor = [UIColor clearColor];
    if (section == 0) l.text = @"M\u00c1Y CH\u1ee6 TUBEREPAIR (T\u1ef0 D\u1ef0 PH\u00d2NG)";
    else if (section == 1) l.text = @"PH\u00c1T L\u1ea0I & GIAO DI\u1ec6N";
    else l.text = @"B\u1ed8 NH\u1eda & TH\u00d4NG TIN";
    [v addSubview:l];
    return v;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"YT18SetCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    cell.backgroundColor = YT18BgColor();
    cell.contentView.backgroundColor = YT18BgColor();
    cell.textLabel.textColor = YT18TextPrimaryColor();
    cell.textLabel.font = [UIFont systemFontOfSize:14.0f];
    cell.detailTextLabel.textColor = YT18TextSecondaryColor();
    cell.detailTextLabel.font = [UIFont systemFontOfSize:11.5f];
    cell.detailTextLabel.text = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.accessoryView = nil;

    YT18Config *cfg = [YT18Config sharedConfig];
    if (indexPath.section == 0) {
        NSArray *names = [cfg presetServerNames];
        cell.textLabel.text = [names objectAtIndex:(NSUInteger)indexPath.row];
        cell.detailTextLabel.text = [cfg serverBaseURLAtIndex:indexPath.row];
        if (cfg.selectedServerIndex == indexPath.row) {
            cell.accessoryType = UITableViewCellAccessoryCheckmark;
        }
    } else if (indexPath.section == 1) {
        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectZero];
        sw.tag = indexPath.row;
        if (indexPath.row == 0) {
            cell.textLabel.text = @"Nghe nh\u1ea1c n\u1ec1n khi t\u1eaft m\u00e0n";
            sw.on = cfg.backgroundAudioEnabled;
        } else if (indexPath.row == 1) {
            cell.textLabel.text = @"T\u1ef1 \u0111\u1ed9ng ph\u00e1t video ti\u1ebfp theo";
            sw.on = cfg.autoplayEnabled;
        } else {
            cell.textLabel.text = @"Giao di\u1ec7n t\u1ed1i (OLED Dark)";
            sw.on = cfg.darkModeEnabled;
        }
        [sw addTarget:self action:@selector(onSwitchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
    } else {
        if (indexPath.row == 0) {
            cell.textLabel.text = @"X\u00f3a b\u1ed9 nh\u1edb \u0111\u1ec7m \u1ea3nh thu nh\u1ecf";
            cell.textLabel.textColor = YT18RedColor();
        } else if (indexPath.row == 1) {
            cell.textLabel.text = @"X\u00f3a to\u00e0n b\u1ed9 l\u1ecbch s\u1eed xem & t\u00ecm ki\u1ebfm";
            cell.textLabel.textColor = YT18RedColor();
        } else {
            cell.textLabel.text = @"YouTube18 v1.0.0";
            cell.detailTextLabel.text = @"Thi\u1ebft k\u1ebf cho iOS 6 (iPhone 4S/5) \u2022 SolidGlass26";
        }
    }
    return cell;
}

- (void)onSwitchChanged:(UISwitch *)sw {
    YT18Config *cfg = [YT18Config sharedConfig];
    if (sw.tag == 0) {
        cfg.backgroundAudioEnabled = sw.on;
    } else if (sw.tag == 1) {
        cfg.autoplayEnabled = sw.on;
    } else if (sw.tag == 2) {
        cfg.darkModeEnabled = sw.on;
        [cfg save];
        [[NSNotificationCenter defaultCenter] postNotificationName:YT18ThemeDidChangeNotification object:nil];
        return;
    }
    [cfg save];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    YT18Config *cfg = [YT18Config sharedConfig];
    if (indexPath.section == 0) {
        if (indexPath.row == 3) {
            UIAlertView *al = [[UIAlertView alloc] initWithTitle:@"Nh\u1eadp URL Server TubeRepair"
                                                         message:@"V\u00ed d\u1ee5: http://tuberepair.uptimetrackers.com"
                                                        delegate:self
                                               cancelButtonTitle:@"H\u1ee7y"
                                               otherButtonTitles:@"L\u01b0u", nil];
            al.alertViewStyle = UIAlertViewStylePlainTextInput;
            UITextField *tf = [al textFieldAtIndex:0];
            tf.text = cfg.customServerURL;
            tf.keyboardType = UIKeyboardTypeURL;
            self.customURLAlert = al;
            [al show];
        } else {
            cfg.selectedServerIndex = indexPath.row;
            [cfg save];
            [self.tableView reloadData];
        }
    } else if (indexPath.section == 2) {
        if (indexPath.row == 0) {
            [[YT18ImageCache sharedCache] clearCache];
            UIAlertView *ok = [[UIAlertView alloc] initWithTitle:@"\u0110\u00e3 x\u00f3a b\u1ed9 nh\u1edb \u0111\u1ec7m"
                                                         message:@"C\u00e1c \u1ea3nh thu nh\u1ecf \u0111\u00e3 \u0111\u01b0\u1ee3c d\u1ecdn s\u1ea1ch."
                                                        delegate:nil
                                               cancelButtonTitle:@"OK"
                                               otherButtonTitles:nil];
            [ok show];
        } else if (indexPath.row == 1) {
            [[YT18LibraryStore sharedStore] clearWatchHistory];
            [[YT18LibraryStore sharedStore] clearRecentSearches];
            UIAlertView *ok = [[UIAlertView alloc] initWithTitle:@"\u0110\u00e3 x\u00f3a l\u1ecbch s\u1eed"
                                                         message:@"L\u1ecbch s\u1eed xem v\u00e0 t\u00ecm ki\u1ebfm \u0111\u00e3 \u0111\u01b0\u1ee3c x\u00f3a."
                                                        delegate:nil
                                               cancelButtonTitle:@"OK"
                                               otherButtonTitles:nil];
            [ok show];
        }
    }
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (alertView == self.customURLAlert && buttonIndex == 1) {
        NSString *txt = [alertView textFieldAtIndex:0].text;
        YT18Config *cfg = [YT18Config sharedConfig];
        if (txt.length > 0) {
            cfg.customServerURL = txt;
            cfg.selectedServerIndex = 3;
            [cfg save];
            [self.tableView reloadData];
        }
    }
}

@end

// ============================================================================
// Root Container (4 Tabs + Floating YouTube Mini-Player + Slide-Up Watch View)
// ============================================================================
@interface YT18RootViewController : UIViewController <YT18VideoSelectionDelegate, YT18WatchDelegate>
@property (nonatomic, strong) UIView *contentContainer;
@property (nonatomic, strong) YT18HomeViewController *homeVC;
@property (nonatomic, strong) YT18SearchViewController *searchVC;
@property (nonatomic, strong) YT18LibraryViewController *libraryVC;
@property (nonatomic, strong) YT18SettingsViewController *settingsVC;
@property (nonatomic, strong) NSArray *tabVCs;
@property (nonatomic, assign) NSInteger activeTabIndex;

@property (nonatomic, strong) UIView *tabBarView;
@property (nonatomic, strong) UIView *tabBarSep;
@property (nonatomic, strong) NSMutableArray *tabButtons;

@property (nonatomic, strong) UIView *miniPlayerBar;
@property (nonatomic, strong) UIImageView *miniThumb;
@property (nonatomic, strong) UILabel *miniTitle;
@property (nonatomic, strong) UILabel *miniAuthor;
@property (nonatomic, strong) UIButton *miniPlayBtn;
@property (nonatomic, strong) UIButton *miniCloseBtn;
@property (nonatomic, strong) UIView *miniSep;

@property (nonatomic, strong) YT18WatchViewController *watchVC;
@property (nonatomic, assign) BOOL watchOpen;
@property (nonatomic, assign) BOOL miniPlayerVisible;
@end

@implementation YT18RootViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = YT18BgColor();

    self.contentContainer = [[UIView alloc] initWithFrame:self.view.bounds];
    [self.view addSubview:self.contentContainer];

    self.homeVC = [[YT18HomeViewController alloc] init];
    self.homeVC.selectionDelegate = self;
    self.searchVC = [[YT18SearchViewController alloc] init];
    self.searchVC.selectionDelegate = self;
    self.libraryVC = [[YT18LibraryViewController alloc] init];
    self.libraryVC.selectionDelegate = self;
    self.settingsVC = [[YT18SettingsViewController alloc] init];

    self.tabVCs = [NSArray arrayWithObjects:self.homeVC, self.searchVC, self.libraryVC, self.settingsVC, nil];
    for (UIViewController *vc in self.tabVCs) {
        [self addChildViewController:vc];
        vc.view.hidden = YES;
        [self.contentContainer addSubview:vc.view];
        [vc didMoveToParentViewController:self];
    }

    [self buildTabBar];
    [self buildMiniPlayer];

    self.watchVC = [[YT18WatchViewController alloc] init];
    self.watchVC.delegate = self;
    [self addChildViewController:self.watchVC];
    self.watchVC.view.hidden = YES;
    [self.view addSubview:self.watchVC.view];
    [self.watchVC didMoveToParentViewController:self];

    self.activeTabIndex = -1;
    [self selectTabIndex:0];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyThemeToAll)
                                                 name:YT18ThemeDidChangeNotification object:nil];
    [self applyThemeToAll];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (BOOL)canBecomeFirstResponder { return YES; }

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self becomeFirstResponder];
}

- (void)remoteControlReceivedWithEvent:(UIEvent *)event {
    [self.watchVC handleRemoteControlEvent:event];
}

- (BOOL)shouldAutorotate { return YES; }

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    if (self.watchOpen) {
        return UIInterfaceOrientationMaskPortrait | UIInterfaceOrientationMaskLandscapeLeft | UIInterfaceOrientationMaskLandscapeRight;
    }
    return UIInterfaceOrientationMaskPortrait;
}

- (void)buildTabBar {
    self.tabBarView = [[UIView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.tabBarView];

    self.tabBarSep = [[UIView alloc] initWithFrame:CGRectZero];
    [self.tabBarView addSubview:self.tabBarSep];

    NSArray *titles = [NSArray arrayWithObjects:
        @"Trang ch\u1ee7", @"T\u00ecm ki\u1ebfm", @"Th\u01b0 vi\u1ec7n", @"C\u00e0i \u0111\u1eb7t", nil];
    self.tabButtons = [NSMutableArray array];
    for (NSUInteger i = 0; i < 4; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.tag = (NSInteger)i;
        [b addTarget:self action:@selector(onTabTapped:) forControlEvents:UIControlEventTouchUpInside];

        UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectZero];
        iv.tag = 101;
        iv.contentMode = UIViewContentModeCenter;
        iv.userInteractionEnabled = NO;
        [b addSubview:iv];

        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectZero];
        lbl.tag = 102;
        lbl.font = [UIFont systemFontOfSize:10.0f];
        lbl.textAlignment = NSTextAlignmentCenter;
        lbl.text = [titles objectAtIndex:i];
        lbl.backgroundColor = [UIColor clearColor];
        lbl.userInteractionEnabled = NO;
        [b addSubview:lbl];

        [self.tabBarView addSubview:b];
        [self.tabButtons addObject:b];
    }
}

- (void)buildMiniPlayer {
    self.miniPlayerBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.miniPlayerBar.hidden = YES;
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onMiniPlayerTapped)];
    [self.miniPlayerBar addGestureRecognizer:tap];
    [self.view addSubview:self.miniPlayerBar];

    self.miniSep = [[UIView alloc] initWithFrame:CGRectZero];
    [self.miniPlayerBar addSubview:self.miniSep];

    self.miniThumb = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.miniThumb.contentMode = UIViewContentModeScaleAspectFill;
    self.miniThumb.clipsToBounds = YES;
    self.miniThumb.backgroundColor = [UIColor blackColor];
    [self.miniPlayerBar addSubview:self.miniThumb];

    self.miniTitle = [[UILabel alloc] initWithFrame:CGRectZero];
    self.miniTitle.font = [UIFont boldSystemFontOfSize:12.5f];
    self.miniTitle.backgroundColor = [UIColor clearColor];
    [self.miniPlayerBar addSubview:self.miniTitle];

    self.miniAuthor = [[UILabel alloc] initWithFrame:CGRectZero];
    self.miniAuthor.font = [UIFont systemFontOfSize:11.0f];
    self.miniAuthor.backgroundColor = [UIColor clearColor];
    [self.miniPlayerBar addSubview:self.miniAuthor];

    self.miniPlayBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.miniPlayBtn addTarget:self action:@selector(onMiniPlayTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.miniPlayerBar addSubview:self.miniPlayBtn];

    self.miniCloseBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.miniCloseBtn addTarget:self action:@selector(onMiniCloseTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.miniPlayerBar addSubview:self.miniCloseBtn];
}

- (void)applyThemeToAll {
    self.view.backgroundColor = YT18BgColor();
    self.tabBarView.backgroundColor = YT18BgColor();
    self.tabBarSep.backgroundColor = YT18SeparatorColor();
    self.miniPlayerBar.backgroundColor = YT18SurfaceColor();
    self.miniSep.backgroundColor = YT18SeparatorColor();
    self.miniTitle.textColor = YT18TextPrimaryColor();
    self.miniAuthor.textColor = YT18TextSecondaryColor();
    [self.miniCloseBtn setImage:YT18DrawIcon(YT18IconClose, 18.0f, YT18TextPrimaryColor(), NO) forState:UIControlStateNormal];
    [self updateMiniPlayIcon];
    [self updateTabStyles];

    [self.homeVC applyTheme];
    [self.searchVC applyTheme];
    [self.libraryVC applyTheme];
    [self.settingsVC applyTheme];
    [self.watchVC applyTheme];
}

- (void)updateTabStyles {
    static const YT18IconType sTabIcons[4] = { YT18IconHome, YT18IconSearch, YT18IconLibrary, YT18IconSettings };
    for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
        UIButton *b = [self.tabButtons objectAtIndex:i];
        BOOL sel = ((NSInteger)i == self.activeTabIndex);
        UIColor *col = sel ? YT18TextPrimaryColor() : YT18TextSecondaryColor();
        UIImageView *iv = (UIImageView *)[b viewWithTag:101];
        UILabel *lbl = (UILabel *)[b viewWithTag:102];
        iv.image = YT18DrawIcon(sTabIcons[i], 22.0f, col, sel);
        lbl.textColor = col;
        lbl.font = sel ? [UIFont boldSystemFontOfSize:10.0f] : [UIFont systemFontOfSize:10.0f];
    }
}

- (void)updateMiniPlayIcon {
    UIImage *img = YT18DrawIcon(self.watchVC.isPlaying ? YT18IconPause : YT18IconPlay, 20.0f, YT18TextPrimaryColor(), YES);
    [self.miniPlayBtn setImage:img forState:UIControlStateNormal];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;
    CGFloat tabH = 50.0f;
    CGFloat miniH = self.miniPlayerVisible ? 54.0f : 0.0f;

    self.tabBarView.frame = CGRectMake(0.0f, h - tabH, w, tabH);
    self.tabBarSep.frame = CGRectMake(0.0f, 0.0f, w, 0.5f);
    CGFloat bw = floorf(w / 4.0f);
    for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
        UIButton *b = [self.tabButtons objectAtIndex:i];
        b.frame = CGRectMake((CGFloat)i * bw, 0.0f, bw, tabH);
        UIView *iv = [b viewWithTag:101];
        UIView *lbl = [b viewWithTag:102];
        iv.frame = CGRectMake(0.0f, 6.0f, bw, 24.0f);
        lbl.frame = CGRectMake(0.0f, 32.0f, bw, 13.0f);
    }

    self.miniPlayerBar.frame = CGRectMake(0.0f, h - tabH - 54.0f, w, 54.0f);
    self.miniSep.frame = CGRectMake(0.0f, 0.0f, w, 0.5f);
    self.miniThumb.frame = CGRectMake(0.0f, 0.5f, 94.0f, 53.5f);
    self.miniCloseBtn.frame = CGRectMake(w - 38.0f, 7.0f, 34.0f, 40.0f);
    self.miniPlayBtn.frame = CGRectMake(w - 76.0f, 7.0f, 36.0f, 40.0f);
    CGFloat tx = 104.0f;
    CGFloat tw = MAX(40.0f, w - tx - 80.0f);
    self.miniTitle.frame = CGRectMake(tx, 10.0f, tw, 17.0f);
    self.miniAuthor.frame = CGRectMake(tx, 29.0f, tw, 15.0f);

    self.contentContainer.frame = CGRectMake(0.0f, 0.0f, w, MAX(0.0f, h - tabH - miniH));
    for (UIViewController *vc in self.tabVCs) {
        vc.view.frame = self.contentContainer.bounds;
    }

    if (self.watchOpen) {
        self.watchVC.view.frame = self.view.bounds;
    }
}

- (void)selectTabIndex:(NSInteger)idx {
    if (idx < 0 || idx >= (NSInteger)self.tabVCs.count) return;
    if (self.activeTabIndex == idx) return;
    self.activeTabIndex = idx;
    for (NSUInteger i = 0; i < self.tabVCs.count; i++) {
        UIViewController *vc = [self.tabVCs objectAtIndex:i];
        vc.view.hidden = ((NSInteger)i != idx);
    }
    [self updateTabStyles];
}

- (void)onTabTapped:(UIButton *)btn {
    [self selectTabIndex:btn.tag];
}

// ============================================================================
// Video Selection & Watch Overlay Transitions
// ============================================================================
- (void)didRequestOpenSearchTab {
    [self selectTabIndex:1];
    [self.searchVC focusSearchInput];
}

- (void)didSelectVideoToPlay:(YT18Video *)video {
    if (!video) return;
    [self.view endEditing:YES];
    [self presentWatchOverlayAnimated:YES];
    [self.watchVC playVideo:video];
}

- (void)presentWatchOverlayAnimated:(BOOL)animated {
    if (self.watchOpen) return;
    self.watchOpen = YES;
    self.miniPlayerVisible = NO;
    self.miniPlayerBar.hidden = YES;

    CGRect b = self.view.bounds;
    self.watchVC.view.hidden = NO;
    if (animated) {
        self.watchVC.view.frame = CGRectOffset(b, 0.0f, b.size.height);
        [UIView animateWithDuration:0.28 delay:0.0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            self.watchVC.view.frame = b;
        } completion:nil];
    } else {
        self.watchVC.view.frame = b;
    }
}

- (void)watchControllerDidRequestMinimize:(YT18WatchViewController *)controller {
    if (!self.watchOpen) return;
    [self.watchVC exitFullscreenIfNeeded];
    [[UIApplication sharedApplication] setStatusBarHidden:NO withAnimation:UIStatusBarAnimationFade];
    self.watchOpen = NO;
    self.miniPlayerVisible = (self.watchVC.currentVideo != nil);
    self.miniPlayerBar.hidden = !self.miniPlayerVisible;
    [self refreshMiniPlayerContent];
    [self viewDidLayoutSubviews];

    CGRect b = self.view.bounds;
    [UIView animateWithDuration:0.25 delay:0.0 options:UIViewAnimationOptionCurveEaseIn animations:^{
        self.watchVC.view.frame = CGRectOffset(b, 0.0f, b.size.height);
    } completion:^(BOOL finished) {
        if (!self.watchOpen) self.watchVC.view.hidden = YES;
    }];
}

- (void)watchController:(YT18WatchViewController *)controller didUpdatePlayingState:(BOOL)isPlaying video:(YT18Video *)video {
    [self refreshMiniPlayerContent];
}

- (void)refreshMiniPlayerContent {
    YT18Video *v = self.watchVC.currentVideo;
    if (!v) return;
    self.miniTitle.text = v.title;
    self.miniAuthor.text = v.author;
    [self updateMiniPlayIcon];
    UIImage *img = [[YT18ImageCache sharedCache] cachedImageForURL:v.thumbnailURL];
    if (img) {
        self.miniThumb.image = img;
    } else if (v.thumbnailURL.length > 0) {
        __weak YT18RootViewController *weakSelf = self;
        [[YT18ImageCache sharedCache] loadImageForURL:v.thumbnailURL completion:^(UIImage *loaded) {
            if (weakSelf && loaded) weakSelf.miniThumb.image = loaded;
        }];
    }
}

- (void)onMiniPlayerTapped {
    [self presentWatchOverlayAnimated:YES];
}

- (void)onMiniPlayTapped {
    [self.watchVC togglePlayPause];
}

- (void)onMiniCloseTapped {
    [self.watchVC stopAndReset];
    self.miniPlayerVisible = NO;
    self.miniPlayerBar.hidden = YES;
    [self viewDidLayoutSubviews];
}

@end

// ============================================================================
// YT18AppDelegate
// ============================================================================
@implementation YT18AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    [application beginReceivingRemoteControlEvents];
    [application setStatusBarStyle:UIStatusBarStyleBlackOpaque animated:NO];

    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.backgroundColor = YT18BgColor();
    self.rootVC = [[YT18RootViewController alloc] init];
    self.window.rootViewController = self.rootVC;
    [self.window makeKeyAndVisible];
    return YES;
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    [self.rootVC.watchVC detachPlayerForBackground];
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    [self.rootVC.watchVC reattachPlayerForForeground];
}

@end
