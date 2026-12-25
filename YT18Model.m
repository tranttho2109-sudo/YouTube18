#import "YT18Model.h"

NSString * const YT18ThemeDidChangeNotification = @"YT18ThemeDidChangeNotification";
NSString * const YT18LibraryDidChangeNotification = @"YT18LibraryDidChangeNotification";

// ============================================================================
// URL Encoding & XML Helpers (iOS 6 Compatible, Zero Crash on Malformed XML)
// ============================================================================
static NSString *YT18PercentEncode(NSString *str) {
    if (!str || str.length == 0) return @"";
    CFStringRef escaped = CFURLCreateStringByAddingPercentEscapes(
        kCFAllocatorDefault,
        (__bridge CFStringRef)str,
        NULL,
        CFSTR("!*'();:@&=+$,/?%#[] "),
        kCFStringEncodingUTF8
    );
    if (!escaped) return @"";
    NSString *res = (__bridge_transfer NSString *)escaped;
    return res;
}

static NSString *YT18NormalizeBaseURL(NSString *raw) {
    if (!raw) return @"http://tuberepair.uptimetrackers.com";
    NSString *s = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    while ([s hasSuffix:@"/"]) {
        s = [s substringToIndex:s.length - 1];
    }
    if (s.length == 0) return @"http://tuberepair.uptimetrackers.com";
    if (![s hasPrefix:@"http://"] && ![s hasPrefix:@"https://"]) {
        s = [@"http://" stringByAppendingString:s];
    }
    return s;
}

static NSString *YT18DecodeXMLEntities(NSString *src) {
    if (!src || src.length == 0) return @"";
    if ([src rangeOfString:@"&"].location == NSNotFound) return src;
    NSMutableString *s = [src mutableCopy];
    [s replaceOccurrencesOfString:@"&quot;" withString:@"\"" options:0 range:NSMakeRange(0, s.length)];
    [s replaceOccurrencesOfString:@"&apos;" withString:@"'" options:0 range:NSMakeRange(0, s.length)];
    [s replaceOccurrencesOfString:@"&#39;"  withString:@"'" options:0 range:NSMakeRange(0, s.length)];
    [s replaceOccurrencesOfString:@"&lt;"   withString:@"<" options:0 range:NSMakeRange(0, s.length)];
    [s replaceOccurrencesOfString:@"&gt;"   withString:@">" options:0 range:NSMakeRange(0, s.length)];
    [s replaceOccurrencesOfString:@"&amp;"  withString:@"&" options:0 range:NSMakeRange(0, s.length)];

    // Numeric HTML entities like &#x27; or &#8211;
    NSUInteger pos = 0;
    while (pos < s.length) {
        NSRange start = [s rangeOfString:@"&#" options:0 range:NSMakeRange(pos, s.length - pos)];
        if (start.location == NSNotFound) break;
        NSRange semi = [s rangeOfString:@";" options:0 range:NSMakeRange(start.location, MIN((NSUInteger)12, s.length - start.location))];
        if (semi.location == NSNotFound) {
            pos = start.location + 2;
            continue;
        }
        NSString *codeStr = [s substringWithRange:NSMakeRange(start.location + 2, semi.location - (start.location + 2))];
        unsigned int val = 0;
        NSScanner *sc = nil;
        if ([codeStr hasPrefix:@"x"] || [codeStr hasPrefix:@"X"]) {
            sc = [NSScanner scannerWithString:[codeStr substringFromIndex:1]];
            [sc scanHexInt:&val];
        } else {
            sc = [NSScanner scannerWithString:codeStr];
            int iv = 0;
            if ([sc scanInt:&iv] && iv > 0) val = (unsigned int)iv;
        }
        if (val > 0 && val <= 0x10FFFF) {
            NSString *rep = nil;
            if (val <= 0xFFFF) {
                unichar ch = (unichar)val;
                rep = [NSString stringWithCharacters:&ch length:1];
            } else {
                uint32_t u = val - 0x10000;
                unichar pair[2];
                pair[0] = (unichar)(0xD800 + (u >> 10));
                pair[1] = (unichar)(0xDC00 + (u & 0x3FF));
                rep = [NSString stringWithCharacters:pair length:2];
            }
            if (rep) {
                [s replaceCharactersInRange:NSMakeRange(start.location, (semi.location - start.location) + 1) withString:rep];
                pos = start.location + rep.length;
                continue;
            }
        }
        pos = semi.location + 1;
    }
    return s;
}

static NSString *YT18ExtractTagInner(NSString *xml, NSString *openPrefix, NSString *closeTag) {
    NSRange rOpen = [xml rangeOfString:openPrefix options:NSCaseInsensitiveSearch];
    if (rOpen.location == NSNotFound) return nil;
    NSUInteger searchStart = rOpen.location + rOpen.length;
    NSRange rGt = [xml rangeOfString:@">" options:0 range:NSMakeRange(searchStart, xml.length - searchStart)];
    if (rGt.location == NSNotFound) return nil;
    // Self-closing tag check
    if (rGt.location > 0 && [xml characterAtIndex:rGt.location - 1] == '/') return @"";
    NSUInteger contentStart = rGt.location + 1;
    NSRange rClose = [xml rangeOfString:closeTag options:NSCaseInsensitiveSearch range:NSMakeRange(contentStart, xml.length - contentStart)];
    if (rClose.location == NSNotFound) return nil;
    NSString *raw = [xml substringWithRange:NSMakeRange(contentStart, rClose.location - contentStart)];
    return YT18DecodeXMLEntities([raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]);
}

static NSString *YT18ExtractAttrInTag(NSString *xml, NSString *tagPrefix, NSString *attrName) {
    NSRange rTag = [xml rangeOfString:tagPrefix options:NSCaseInsensitiveSearch];
    if (rTag.location == NSNotFound) return nil;
    NSUInteger start = rTag.location;
    NSRange rEnd = [xml rangeOfString:@">" options:0 range:NSMakeRange(start, xml.length - start)];
    if (rEnd.location == NSNotFound) return nil;
    NSString *tagStr = [xml substringWithRange:NSMakeRange(start, rEnd.location - start + 1)];

    NSString *needleD = [attrName stringByAppendingString:@"=\""];
    NSRange rAttr = [tagStr rangeOfString:needleD options:NSCaseInsensitiveSearch];
    NSString *quote = @"\"";
    if (rAttr.location == NSNotFound) {
        NSString *needleS = [attrName stringByAppendingString:@"='"];
        rAttr = [tagStr rangeOfString:needleS options:NSCaseInsensitiveSearch];
        quote = @"'";
    }
    if (rAttr.location == NSNotFound) return nil;
    NSUInteger valStart = rAttr.location + rAttr.length;
    NSRange rValEnd = [tagStr rangeOfString:quote options:0 range:NSMakeRange(valStart, tagStr.length - valStart)];
    if (rValEnd.location == NSNotFound) return nil;
    return YT18DecodeXMLEntities([tagStr substringWithRange:NSMakeRange(valStart, rValEnd.location - valStart)]);
}

static NSArray *YT18ParseFeedXML(NSString *xml) {
    if (!xml || xml.length < 30) return [NSArray array];
    NSMutableArray *videos = [NSMutableArray array];
    NSMutableSet *seenIds = [NSMutableSet set];

    NSUInteger cursor = 0;
    while (cursor < xml.length) {
        NSRange rStart = [xml rangeOfString:@"<entry" options:NSCaseInsensitiveSearch range:NSMakeRange(cursor, xml.length - cursor)];
        if (rStart.location == NSNotFound) break;
        NSRange rEnd = [xml rangeOfString:@"</entry>" options:NSCaseInsensitiveSearch range:NSMakeRange(rStart.location, xml.length - rStart.location)];
        if (rEnd.location == NSNotFound) break;
        cursor = rEnd.location + rEnd.length;

        NSString *entry = [xml substringWithRange:NSMakeRange(rStart.location, cursor - rStart.location)];

        NSString *vid = YT18ExtractTagInner(entry, @"<yt:videoid", @"</yt:videoid>");
        if (vid.length == 0) {
            NSRange wv = [entry rangeOfString:@"watch?v="];
            if (wv.location != NSNotFound && wv.location + 19 <= entry.length) {
                vid = [entry substringWithRange:NSMakeRange(wv.location + 8, 11)];
            }
        }
        if (vid.length < 6 || vid.length > 20) continue;
        if ([seenIds containsObject:vid]) continue;
        [seenIds addObject:vid];

        NSString *title = YT18ExtractTagInner(entry, @"<media:title", @"</media:title>");
        if (title.length == 0) title = YT18ExtractTagInner(entry, @"<title", @"</title>");
        if (title.length == 0) continue;

        NSString *author = YT18ExtractTagInner(entry, @"<name", @"</name>");
        if (author.length == 0) author = YT18ExtractAttrInTag(entry, @"<media:credit", @"yt:display");
        if (author.length == 0) author = @"YouTube";

        NSString *channelId = YT18ExtractTagInner(entry, @"<yt:uploaderId", @"</yt:uploaderId>");
        if (channelId.length == 0) channelId = YT18ExtractTagInner(entry, @"<yt:userId", @"</yt:userId>");

        NSString *durStr = YT18ExtractAttrInTag(entry, @"<yt:duration", @"seconds");
        NSInteger dur = durStr ? [durStr integerValue] : 0;

        NSString *viewStr = YT18ExtractAttrInTag(entry, @"<yt:statistics", @"viewCount");
        double views = viewStr ? [viewStr doubleValue] : 0.0;

        NSString *pub = YT18ExtractTagInner(entry, @"<yt:uploaded", @"</yt:uploaded>");
        if (pub.length == 0 || [pub hasPrefix:@"1970-"]) {
            NSString *pub2 = YT18ExtractTagInner(entry, @"<published", @"</published>");
            if (pub2.length > 0 && ![pub2 hasPrefix:@"1970-"]) pub = pub2;
        }
        if ([pub hasPrefix:@"1970-"]) pub = @"";

        NSString *desc = YT18ExtractTagInner(entry, @"<media:description", @"</media:description>");

        YT18Video *v = [[YT18Video alloc] init];
        v.videoId = vid;
        v.title = title;
        v.author = author;
        v.channelId = channelId ? channelId : @"";
        v.durationSeconds = dur;
        v.viewCount = views;
        v.publishedDate = pub ? pub : @"";
        v.descriptionText = desc ? desc : @"";
        // Plain HTTP i.ytimg.com 16:9 thumbnail (ultra fast on iPhone 4S, zero SSL failure)
        v.thumbnailURL = [NSString stringWithFormat:@"http://i.ytimg.com/vi/%@/mqdefault.jpg", vid];
        [videos addObject:v];
    }
    return videos;
}

// ============================================================================
// YT18Video
// ============================================================================
@implementation YT18Video

- (NSDictionary *)toDictionary {
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    if (self.videoId) [d setObject:self.videoId forKey:@"videoId"];
    if (self.title) [d setObject:self.title forKey:@"title"];
    if (self.author) [d setObject:self.author forKey:@"author"];
    if (self.channelId) [d setObject:self.channelId forKey:@"channelId"];
    if (self.publishedDate) [d setObject:self.publishedDate forKey:@"publishedDate"];
    if (self.descriptionText) [d setObject:self.descriptionText forKey:@"descriptionText"];
    if (self.thumbnailURL) [d setObject:self.thumbnailURL forKey:@"thumbnailURL"];
    [d setObject:[NSNumber numberWithInteger:self.durationSeconds] forKey:@"durationSeconds"];
    [d setObject:[NSNumber numberWithDouble:self.viewCount] forKey:@"viewCount"];
    return d;
}

+ (YT18Video *)fromDictionary:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    NSString *vid = [dict objectForKey:@"videoId"];
    if (![vid isKindOfClass:[NSString class]] || vid.length == 0) return nil;
    YT18Video *v = [[YT18Video alloc] init];
    v.videoId = vid;
    v.title = [dict objectForKey:@"title"] ? [dict objectForKey:@"title"] : @"";
    v.author = [dict objectForKey:@"author"] ? [dict objectForKey:@"author"] : @"YouTube";
    v.channelId = [dict objectForKey:@"channelId"] ? [dict objectForKey:@"channelId"] : @"";
    v.publishedDate = [dict objectForKey:@"publishedDate"] ? [dict objectForKey:@"publishedDate"] : @"";
    v.descriptionText = [dict objectForKey:@"descriptionText"] ? [dict objectForKey:@"descriptionText"] : @"";
    v.thumbnailURL = [dict objectForKey:@"thumbnailURL"] ? [dict objectForKey:@"thumbnailURL"]
        : [NSString stringWithFormat:@"http://i.ytimg.com/vi/%@/mqdefault.jpg", vid];
    v.durationSeconds = [[dict objectForKey:@"durationSeconds"] integerValue];
    v.viewCount = [[dict objectForKey:@"viewCount"] doubleValue];
    return v;
}

@end

// ============================================================================
// YT18Config
// ============================================================================
@implementation YT18Config

+ (YT18Config *)sharedConfig {
    static YT18Config *sCfg = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sCfg = [[YT18Config alloc] init];
    });
    return sCfg;
}

- (id)init {
    self = [super init];
    if (self) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        self.selectedServerIndex = [ud objectForKey:@"YT18ServerIdx"] ? [ud integerForKey:@"YT18ServerIdx"] : 0;
        NSString *custom = [ud stringForKey:@"YT18CustomServerURL"];
        self.customServerURL = custom.length > 0 ? custom : @"http://tuberepair.uptimetrackers.com";
        self.backgroundAudioEnabled = [ud objectForKey:@"YT18BgAudio"] ? [ud boolForKey:@"YT18BgAudio"] : YES;
        self.autoplayEnabled = [ud objectForKey:@"YT18Autoplay"] ? [ud boolForKey:@"YT18Autoplay"] : YES;
        self.darkModeEnabled = [ud objectForKey:@"YT18DarkMode"] ? [ud boolForKey:@"YT18DarkMode"] : YES;
    }
    return self;
}

- (NSArray *)presetServerNames {
    return [NSArray arrayWithObjects:
        @"TubeRepair Ch\u00ednh (Nhanh)",
        @"TubeRepair HD (720p)",
        @"TubeRepair Litten (D\u1ef1 ph\u00f2ng)",
        @"Server t\u00f9y ch\u1ec9nh (Custom URL)",
        nil];
}

- (NSArray *)presetServerURLs {
    return [NSArray arrayWithObjects:
        @"http://tuberepair.uptimetrackers.com",
        @"http://hdtuberepair.uptimetrackers.com",
        @"https://tuberepair.litten.ca",
        nil];
}

- (NSString *)serverBaseURLAtIndex:(NSInteger)idx {
    NSArray *urls = [self presetServerURLs];
    if (idx >= 0 && idx < (NSInteger)urls.count) {
        return [urls objectAtIndex:(NSUInteger)idx];
    }
    return YT18NormalizeBaseURL(self.customServerURL);
}

- (NSString *)activeServerBaseURL {
    return [self serverBaseURLAtIndex:self.selectedServerIndex];
}

- (NSString *)activeServerDisplayName {
    NSArray *names = [self presetServerNames];
    if (self.selectedServerIndex >= 0 && self.selectedServerIndex < (NSInteger)names.count) {
        return [names objectAtIndex:(NSUInteger)self.selectedServerIndex];
    }
    return [names objectAtIndex:0];
}

- (void)save {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:self.selectedServerIndex forKey:@"YT18ServerIdx"];
    [ud setObject:(self.customServerURL ? self.customServerURL : @"") forKey:@"YT18CustomServerURL"];
    [ud setBool:self.backgroundAudioEnabled forKey:@"YT18BgAudio"];
    [ud setBool:self.autoplayEnabled forKey:@"YT18Autoplay"];
    [ud setBool:self.darkModeEnabled forKey:@"YT18DarkMode"];
    [ud synchronize];
}

@end

// ============================================================================
// YT18LibraryStore
// ============================================================================
@interface YT18LibraryStore ()
@property (nonatomic, strong) NSMutableArray *historyList;
@property (nonatomic, strong) NSMutableArray *savedList;
@property (nonatomic, strong) NSMutableArray *searchList;
@end

@implementation YT18LibraryStore

+ (YT18LibraryStore *)sharedStore {
    static YT18LibraryStore *sStore = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sStore = [[YT18LibraryStore alloc] init];
    });
    return sStore;
}

- (id)init {
    self = [super init];
    if (self) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        self.historyList = [NSMutableArray array];
        self.savedList = [NSMutableArray array];
        self.searchList = [NSMutableArray array];

        NSArray *rawH = [ud objectForKey:@"YT18History_v1"];
        if ([rawH isKindOfClass:[NSArray class]]) {
            for (NSDictionary *d in rawH) {
                YT18Video *v = [YT18Video fromDictionary:d];
                if (v) [self.historyList addObject:v];
            }
        }
        NSArray *rawS = [ud objectForKey:@"YT18Saved_v1"];
        if ([rawS isKindOfClass:[NSArray class]]) {
            for (NSDictionary *d in rawS) {
                YT18Video *v = [YT18Video fromDictionary:d];
                if (v) [self.savedList addObject:v];
            }
        }
        NSArray *rawQ = [ud objectForKey:@"YT18Searches_v1"];
        if ([rawQ isKindOfClass:[NSArray class]]) {
            for (id q in rawQ) {
                if ([q isKindOfClass:[NSString class]] && ((NSString *)q).length > 0) {
                    [self.searchList addObject:q];
                }
            }
        }
    }
    return self;
}

- (void)persistAll {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSMutableArray *hArr = [NSMutableArray arrayWithCapacity:self.historyList.count];
    for (YT18Video *v in self.historyList) [hArr addObject:[v toDictionary]];
    NSMutableArray *sArr = [NSMutableArray arrayWithCapacity:self.savedList.count];
    for (YT18Video *v in self.savedList) [sArr addObject:[v toDictionary]];
    [ud setObject:hArr forKey:@"YT18History_v1"];
    [ud setObject:sArr forKey:@"YT18Saved_v1"];
    [ud setObject:self.searchList forKey:@"YT18Searches_v1"];
    [ud synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:YT18LibraryDidChangeNotification object:nil];
}

- (NSArray *)watchHistory { return [self.historyList copy]; }
- (NSArray *)savedVideos  { return [self.savedList copy]; }
- (NSArray *)recentSearches { return [self.searchList copy]; }

- (void)recordWatchedVideo:(YT18Video *)video {
    if (!video || video.videoId.length == 0) return;
    for (NSInteger i = (NSInteger)self.historyList.count - 1; i >= 0; i--) {
        YT18Video *existing = [self.historyList objectAtIndex:(NSUInteger)i];
        if ([existing.videoId isEqualToString:video.videoId]) {
            [self.historyList removeObjectAtIndex:(NSUInteger)i];
        }
    }
    [self.historyList insertObject:video atIndex:0];
    while (self.historyList.count > 50) [self.historyList removeLastObject];
    [self persistAll];
}

- (void)clearWatchHistory {
    [self.historyList removeAllObjects];
    [self persistAll];
}

- (BOOL)isVideoSaved:(NSString *)videoId {
    if (videoId.length == 0) return NO;
    for (YT18Video *v in self.savedList) {
        if ([v.videoId isEqualToString:videoId]) return YES;
    }
    return NO;
}

- (BOOL)toggleSavedVideo:(YT18Video *)video {
    if (!video || video.videoId.length == 0) return NO;
    for (NSUInteger i = 0; i < self.savedList.count; i++) {
        YT18Video *v = [self.savedList objectAtIndex:i];
        if ([v.videoId isEqualToString:video.videoId]) {
            [self.savedList removeObjectAtIndex:i];
            [self persistAll];
            return NO;
        }
    }
    [self.savedList insertObject:video atIndex:0];
    while (self.savedList.count > 80) [self.savedList removeLastObject];
    [self persistAll];
    return YES;
}

- (void)addRecentSearch:(NSString *)query {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) return;
    for (NSInteger i = (NSInteger)self.searchList.count - 1; i >= 0; i--) {
        if ([[self.searchList objectAtIndex:(NSUInteger)i] caseInsensitiveCompare:trimmed] == NSOrderedSame) {
            [self.searchList removeObjectAtIndex:(NSUInteger)i];
        }
    }
    [self.searchList insertObject:trimmed atIndex:0];
    while (self.searchList.count > 20) [self.searchList removeLastObject];
    [self persistAll];
}

- (void)removeRecentSearchAtIndex:(NSUInteger)index {
    if (index < self.searchList.count) {
        [self.searchList removeObjectAtIndex:index];
        [self persistAll];
    }
}

- (void)clearRecentSearches {
    [self.searchList removeAllObjects];
    [self persistAll];
}

@end

// ============================================================================
// YT18ImageCache (Async, Deduplicated, Smooth 60 FPS Scrolling)
// ============================================================================
@interface YT18ImageCache ()
@property (nonatomic, strong) NSCache *memCache;
@property (nonatomic, strong) NSMutableDictionary *inFlight;
@property (nonatomic, strong) NSOperationQueue *netQueue;
@end

@implementation YT18ImageCache

+ (YT18ImageCache *)sharedCache {
    static YT18ImageCache *sCache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sCache = [[YT18ImageCache alloc] init];
    });
    return sCache;
}

- (id)init {
    self = [super init];
    if (self) {
        self.memCache = [[NSCache alloc] init];
        self.memCache.countLimit = 85;
        self.inFlight = [NSMutableDictionary dictionary];
        self.netQueue = [[NSOperationQueue alloc] init];
        self.netQueue.maxConcurrentOperationCount = 4;
    }
    return self;
}

- (UIImage *)cachedImageForURL:(NSString *)urlString {
    if (urlString.length == 0) return nil;
    return [self.memCache objectForKey:urlString];
}

- (void)loadImageForURL:(NSString *)urlString completion:(void (^)(UIImage *image))completion {
    if (urlString.length == 0) {
        if (completion) completion(nil);
        return;
    }
    UIImage *cached = [self.memCache objectForKey:urlString];
    if (cached) {
        if (completion) completion(cached);
        return;
    }
    NSMutableArray *callbacks = [self.inFlight objectForKey:urlString];
    if (callbacks) {
        if (completion) [callbacks addObject:[completion copy]];
        return;
    }
    callbacks = [NSMutableArray array];
    if (completion) [callbacks addObject:[completion copy]];
    [self.inFlight setObject:callbacks forKey:urlString];

    NSURL *url = [NSURL URLWithString:urlString];
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url
                                                       cachePolicy:NSURLRequestReturnCacheDataElseLoad
                                                   timeoutInterval:12.0];
    [req setValue:@"YouTube/2.0.0 (iPhone; iOS 6.1.3)" forHTTPHeaderField:@"User-Agent"];

    __weak YT18ImageCache *weakSelf = self;
    [NSURLConnection sendAsynchronousRequest:req queue:self.netQueue completionHandler:^(NSURLResponse *resp, NSData *data, NSError *err) {
        UIImage *img = nil;
        if (!err && data.length > 100) {
            UIImage *raw = [UIImage imageWithData:data];
            if (raw) {
                // Pre-decode thumbnail off main thread for zero scroll stutter
                UIGraphicsBeginImageContextWithOptions(raw.size, YES, 1.0f);
                [raw drawInRect:CGRectMake(0.0f, 0.0f, raw.size.width, raw.size.height)];
                img = UIGraphicsGetImageFromCurrentImageContext();
                UIGraphicsEndImageContext();
                if (!img) img = raw;
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            YT18ImageCache *strongSelf = weakSelf;
            if (!strongSelf) return;
            if (img) [strongSelf.memCache setObject:img forKey:urlString];
            NSArray *cbs = [[strongSelf.inFlight objectForKey:urlString] copy];
            [strongSelf.inFlight removeObjectForKey:urlString];
            for (void (^cb)(UIImage *) in cbs) {
                cb(img);
            }
        });
    }];
}

- (void)clearCache {
    [self.memCache removeAllObjects];
    [[NSURLCache sharedURLCache] removeAllCachedResponses];
}

@end

// ============================================================================
// YT18APIClient (TubeRepair XML + Auto Server Fallback)
// ============================================================================
@interface YT18APIClient ()
@property (nonatomic, strong) NSOperationQueue *apiQueue;
@end

@implementation YT18APIClient

+ (YT18APIClient *)sharedClient {
    static YT18APIClient *sClient = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sClient = [[YT18APIClient alloc] init];
    });
    return sClient;
}

- (id)init {
    self = [super init];
    if (self) {
        self.apiQueue = [[NSOperationQueue alloc] init];
        self.apiQueue.maxConcurrentOperationCount = 3;
    }
    return self;
}

- (NSArray *)fallbackServerBaseURLs {
    YT18Config *cfg = [YT18Config sharedConfig];
    NSMutableArray *list = [NSMutableArray array];
    NSString *primary = [cfg activeServerBaseURL];
    if (primary.length > 0) [list addObject:primary];
    for (NSString *u in [cfg presetServerURLs]) {
        if (![list containsObject:u]) [list addObject:u];
    }
    return list;
}

- (void)fetchFeedPath:(NSString *)path
              servers:(NSArray *)servers
          serverIndex:(NSUInteger)idx
           completion:(void (^)(NSArray *videos, NSError *error))completion {
    if (idx >= servers.count) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSError *err = [NSError errorWithDomain:@"YT18API" code:-1
                                           userInfo:[NSDictionary dictionaryWithObject:@"Kh\u00f4ng th\u1ec3 k\u1ebft n\u1ed1i m\u00e1y ch\u1ee7 TubeRepair."
                                                                                forKey:NSLocalizedDescriptionKey]];
            if (completion) completion([NSArray array], err);
        });
        return;
    }

    NSString *base = [servers objectAtIndex:idx];
    NSString *fullURLStr = [base stringByAppendingString:path];
    NSURL *url = [NSURL URLWithString:fullURLStr];
    if (!url) {
        [self fetchFeedPath:path servers:servers serverIndex:idx + 1 completion:completion];
        return;
    }

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url
                                                       cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                   timeoutInterval:14.0];
    [req setValue:@"YouTube/2.0.0 (iPhone; iOS 6.1.3)" forHTTPHeaderField:@"User-Agent"];

    __weak YT18APIClient *weakSelf = self;
    [NSURLConnection sendAsynchronousRequest:req queue:self.apiQueue completionHandler:^(NSURLResponse *resp, NSData *data, NSError *err) {
        NSInteger statusCode = 0;
        if ([resp isKindOfClass:[NSHTTPURLResponse class]]) {
            statusCode = [(NSHTTPURLResponse *)resp statusCode];
        }
        NSArray *parsed = nil;
        if (!err && statusCode == 200 && data.length > 60) {
            NSString *xml = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (!xml) xml = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
            parsed = YT18ParseFeedXML(xml);
        }
        if (parsed.count > 0) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(parsed, nil);
            });
        } else {
            [weakSelf fetchFeedPath:path servers:servers serverIndex:idx + 1 completion:completion];
        }
    }];
}

- (void)fetchPopularWithCompletion:(void (^)(NSArray *videos, NSError *error))completion {
    NSArray *servers = [self fallbackServerBaseURLs];
    [self fetchFeedPath:@"/feeds/api/standardfeeds/most_popular?v=2&max-results=24"
                servers:servers
            serverIndex:0
             completion:completion];
}

- (void)searchVideosWithQuery:(NSString *)query completion:(void (^)(NSArray *videos, NSError *error))completion {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        [self fetchPopularWithCompletion:completion];
        return;
    }
    NSString *enc = YT18PercentEncode(trimmed);
    NSString *path = [NSString stringWithFormat:@"/feeds/api/videos?q=%@&v=2&max-results=24", enc];
    NSArray *servers = [self fallbackServerBaseURLs];
    [self fetchFeedPath:path servers:servers serverIndex:0 completion:completion];
}

- (void)fetchRelatedForVideoId:(NSString *)videoId completion:(void (^)(NSArray *videos, NSError *error))completion {
    if (videoId.length == 0) {
        if (completion) completion([NSArray array], nil);
        return;
    }
    NSString *path = [NSString stringWithFormat:@"/feeds/api/videos/%@/related?v=2&max-results=16", videoId];
    NSArray *servers = [self fallbackServerBaseURLs];
    [self fetchFeedPath:path servers:servers serverIndex:0 completion:completion];
}

- (NSURL *)streamURLForVideoId:(NSString *)videoId serverBaseURL:(NSString *)baseURL {
    if (videoId.length == 0) return nil;
    NSString *base = baseURL.length > 0 ? YT18NormalizeBaseURL(baseURL) : [[YT18Config sharedConfig] activeServerBaseURL];
    return [NSURL URLWithString:[NSString stringWithFormat:@"%@/getvideo/%@", base, videoId]];
}

@end
