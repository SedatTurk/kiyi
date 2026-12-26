// Apple'ın perl'i içinde yüklenir: macOS, çalan medya bilgisini yalnız Apple imzalı süreçlere verir.
// stdin'den komut okur, stdin kapanınca (Kenar kapanınca) kendiliğinden biter.
#import <Foundation/Foundation.h>
#import <dlfcn.h>
typedef void (*InfoFn)(dispatch_queue_t, void (^)(CFDictionaryRef));
typedef Boolean (*CmdFn)(int, CFDictionaryRef);
typedef void (*SeekFn)(double);

void kenar_medya(void) {
    void *h = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW);
    InfoFn info = h ? (InfoFn)dlsym(h, "MRMediaRemoteGetNowPlayingInfo") : NULL;
    CmdFn cmd = h ? (CmdFn)dlsym(h, "MRMediaRemoteSendCommand") : NULL;
    SeekFn seek = h ? (SeekFn)dlsym(h, "MRMediaRemoteSetElapsedTime") : NULL;
    char line[128];
    while (fgets(line, sizeof line, stdin)) { @autoreleasepool {
        if (!strncmp(line, "toggle", 6) && cmd) cmd(2, NULL);
        else if (!strncmp(line, "next", 4) && cmd) cmd(4, NULL);
        else if (!strncmp(line, "prev", 4) && cmd) cmd(5, NULL);
        else if (!strncmp(line, "seek ", 5) && seek) seek(atof(line + 5));
        else if (!strncmp(line, "info", 4)) {
            __block NSMutableDictionary *out = [NSMutableDictionary dictionary];
            dispatch_semaphore_t s = dispatch_semaphore_create(0);
            if (info) {
                info(dispatch_get_global_queue(0, 0), ^(CFDictionaryRef d) {
                    NSDictionary *i = (__bridge NSDictionary *)d;
                    NSMutableDictionary *r = [NSMutableDictionary dictionary];
                    NSString *p = @"kMRMediaRemoteNowPlayingInfo";
                    r[@"title"] = i[[p stringByAppendingString:@"Title"]];
                    r[@"artist"] = i[[p stringByAppendingString:@"Artist"]];
                    NSNumber *dur = i[[p stringByAppendingString:@"Duration"]];
                    NSNumber *el = i[[p stringByAppendingString:@"ElapsedTime"]];
                    NSNumber *rate = i[[p stringByAppendingString:@"PlaybackRate"]];
                    NSDate *ts = i[[p stringByAppendingString:@"Timestamp"]];
                    if (dur && isfinite(dur.doubleValue)) r[@"duration"] = dur;
                    if (el) {
                        double e = el.doubleValue;
                        if (ts && rate.doubleValue > 0) e += -ts.timeIntervalSinceNow * rate.doubleValue;
                        if (isfinite(e)) r[@"elapsed"] = @(e);
                    }
                    if (rate) r[@"rate"] = rate;
                    out = r;
                    dispatch_semaphore_signal(s);
                });
                dispatch_semaphore_wait(s, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC));
            }
            NSData *j = [NSJSONSerialization dataWithJSONObject:out options:0 error:nil];
            if (j) { fwrite(j.bytes, 1, j.length, stdout); }
            fputc('\n', stdout); fflush(stdout);
        }
    } }
}
