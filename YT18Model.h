#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

extern NSString * const YT18ThemeDidChangeNotification;
extern NSString * const YT18LibraryDidChangeNotification;

@interface YT18Video : NSObject
@property (nonatomic, copy) NSString *videoId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *author;
@property (nonatomic, copy) NSString *channelId;
@property (nonatomic, copy) NSString *publishedDate;
@property (nonatomic, copy) NSString *descriptionText;
@property (nonatomic, copy) NSString *thumbnailURL;
@property (nonatomic, assign) NSInteger durationSeconds;
@property (nonatomic, assign) double viewCount;
- (NSDictionary *)toDictionary;
+ (YT18Video *)fromDictionary:(NSDictionary *)dict;
@end

@interface YT18Config : NSObject
+ (YT18Config *)sharedConfig;
@property (nonatomic, assign) NSInteger selectedServerIndex; // 0=Main, 1=HD, 2=Litten, 3=Custom
@property (nonatomic, copy) NSString *customServerURL;
@property (nonatomic, assign) BOOL backgroundAudioEnabled;
@property (nonatomic, assign) BOOL autoplayEnabled;
@property (nonatomic, assign) BOOL darkModeEnabled;
- (NSArray *)presetServerNames;
- (NSArray *)presetServerURLs;
- (NSString *)activeServerBaseURL;
- (NSString *)serverBaseURLAtIndex:(NSInteger)idx;
- (NSString *)activeServerDisplayName;
- (void)save;
@end

@interface YT18LibraryStore : NSObject
+ (YT18LibraryStore *)sharedStore;
- (NSArray *)watchHistory;
- (NSArray *)savedVideos;
- (NSArray *)recentSearches;
- (void)recordWatchedVideo:(YT18Video *)video;
- (void)clearWatchHistory;
- (BOOL)isVideoSaved:(NSString *)videoId;
- (BOOL)toggleSavedVideo:(YT18Video *)video;
- (void)addRecentSearch:(NSString *)query;
- (void)removeRecentSearchAtIndex:(NSUInteger)index;
- (void)clearRecentSearches;
@end

@interface YT18ImageCache : NSObject
+ (YT18ImageCache *)sharedCache;
- (UIImage *)cachedImageForURL:(NSString *)urlString;
- (void)loadImageForURL:(NSString *)urlString completion:(void (^)(UIImage *image))completion;
- (void)clearCache;
@end

@interface YT18APIClient : NSObject
+ (YT18APIClient *)sharedClient;
- (void)fetchPopularWithCompletion:(void (^)(NSArray *videos, NSError *error))completion;
- (void)searchVideosWithQuery:(NSString *)query completion:(void (^)(NSArray *videos, NSError *error))completion;
- (void)fetchRelatedForVideoId:(NSString *)videoId completion:(void (^)(NSArray *videos, NSError *error))completion;
- (NSURL *)streamURLForVideoId:(NSString *)videoId serverBaseURL:(NSString *)baseURL;
- (NSArray *)fallbackServerBaseURLs;
@end
