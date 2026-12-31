// SPDX-License-Identifier: MIT
// Original artwork and gameplay. SpringBoard class names observed in Carryseed.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

static UIColor *Ink(void) { return [UIColor colorWithRed:.10 green:.18 blue:.23 alpha:1]; }
static UIColor *Mint(void) { return [UIColor colorWithRed:.60 green:.91 blue:.73 alpha:1]; }
static UIColor *Gold(void) { return [UIColor colorWithRed:1 green:.77 blue:.35 alpha:1]; }
static void Fill(CGRect rect, CGFloat radius, UIColor *color) {
    [color setFill]; [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius] fill];
}
static void Line(CGPoint a, CGPoint b, UIColor *c, CGFloat width) {
    UIBezierPath *p=[UIBezierPath bezierPath]; [p moveToPoint:a]; [p addLineToPoint:b];
    p.lineWidth=width; p.lineCapStyle=kCGLineCapRound; [c setStroke]; [p stroke];
}
static void Text(NSString *s, CGRect r, CGFloat size, UIColor *color, BOOL bold) {
    [s drawInRect:r withAttributes:@{NSFontAttributeName:bold?[UIFont boldSystemFontOfSize:size]:[UIFont systemFontOfSize:size], NSForegroundColorAttributeName:color}];
}
static void Collect(UIView *v, NSMutableArray<UIView *> *out) {
    if ([NSStringFromClass(v.class) isEqualToString:@"SBIconView"]) { [out addObject:v]; return; }
    for (UIView *s in v.subviews) Collect(s,out);
}

@interface WFStone : NSObject
@property (weak) UIView *view;
@property CGAffineTransform original;
@property NSInteger slot;
@end
@implementation WFStone
@end

@interface WFPlay : UIView
@property CGPoint start, finish, tip;
@property (weak) UIWindow *home;
@property NSMutableArray<WFStone *> *stones;
@property WFStone *held;
@property CGSize preparedSize;
@property CGPoint dragOrigin;
@property CGAffineTransform dragTransform;
@property NSInteger dragSlot;
@property CGFloat progress;
@property BOOL dragging, bridged, walking, delivered;
@property NSInteger gardens;
@property CFTimeInterval last;
@property CADisplayLink *clock;
@property UILabel *status, *subtitle;
@property UIButton *send, *close, *reset;
@property (copy) void (^onClose)(void);
@end

@implementation WFPlay
- (UIButton *)button:(NSString *)title action:(SEL)selector {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal]; [b setTitleColor:Ink() forState:UIControlStateNormal];
    b.titleLabel.font=[UIFont boldSystemFontOfSize:15]; b.backgroundColor=Mint(); b.layer.cornerRadius=19;
    [b addTarget:self action:selector forControlEvents:UIControlEventTouchUpInside]; [self addSubview:b]; return b;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.opaque=NO; self.backgroundColor=UIColor.clearColor;
        _gardens=[[NSUserDefaults standardUserDefaults] integerForKey:@"dev.mtweak.wayfarer.gardens"];
        _status=[UILabel new]; _status.textColor=Ink(); _status.font=[UIFont boldSystemFontOfSize:24]; [self addSubview:_status];
        _subtitle=[UILabel new]; _subtitle.textColor=Ink(); _subtitle.font=[UIFont systemFontOfSize:13]; _subtitle.numberOfLines=2; [self addSubview:_subtitle];
        _close=[self button:@"Close" action:@selector(leave)]; _close.backgroundColor=[UIColor colorWithWhite:1 alpha:.8];
        _reset=[self button:@"Try again" action:@selector(restart)]; _reset.backgroundColor=[UIColor colorWithWhite:1 alpha:.8];
        _send=[self button:@"Start journey" action:@selector(go)];
        UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(bridge:)];
        [self addGestureRecognizer:pan];
        _clock=[CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
        [_clock addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        _clock.preferredFramesPerSecond=30; _clock.paused=YES;
        [self restart];
    } return self;
}
- (void)leave { for (WFStone *stone in _stones) stone.view.transform=stone.original; [_clock invalidate]; _clock=nil; [self removeFromSuperview]; if (_onClose) _onClose(); }
- (void)restart {
    for (WFStone *stone in _stones) { stone.view.transform=stone.original; stone.slot=-1; }
    _held=nil;
    _clock.paused=YES; _last=0; _walking=NO; _delivered=NO; _bridged=NO; _dragging=NO; _progress=0;
    _status.text=@"Make a path of icons"; _subtitle.text=@"Move the three glowing app icons onto the dots.\nYour apps are the stepping stones.";
    [_send setTitle:@"Start journey" forState:UIControlStateNormal]; _send.enabled=NO; _send.alpha=.45;
    self.accessibilityValue=@"waiting for icon path"; [self setNeedsDisplay];
}
- (void)layoutSubviews {
    [super layoutSubviews]; CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    CGFloat top=MAX(self.safeAreaInsets.top,28)+10;
    _close.frame=CGRectMake(w-90,top,70,36); _reset.frame=CGRectMake(w-188,top,90,36);
    CGFloat panelY=top+53;
    _status.frame=CGRectMake(34,panelY+18,w-68,32); _subtitle.frame=CGRectMake(34,panelY+56,w-68,40);
    _send.frame=CGRectMake(w/2-100,h-MAX(self.safeAreaInsets.bottom,24)-72,200,48);
    if (CGSizeEqualToSize(_preparedSize,self.bounds.size) && _stones.count) return;
    for (WFStone *stone in _stones) stone.view.transform=stone.original;
    _preparedSize=self.bounds.size;
    NSMutableArray<UIView *> *icons=[NSMutableArray array];
    if (_home) Collect(_home,icons);
    NSMutableArray<UIView *> *visible=[NSMutableArray array];
    for (UIView *v in icons) {
        BOOL shown=YES;
        for (UIView *ancestor=v;ancestor;ancestor=ancestor.superview)
            if (ancestor.hidden || ancestor.alpha<.5) { shown=NO;break; }
        CGRect r=[v convertRect:v.bounds toView:self];
        if (shown && !v.hidden && v.alpha>.5 && CGRectGetMidX(r)>25 && CGRectGetMidX(r)<w-95 && CGRectGetMinY(r)>top+160 && CGRectGetMaxY(r)<h-100)
            [visible addObject:v];
    }
    [visible sortUsingComparator:^NSComparisonResult(UIView *a,UIView *b){
        CGRect x=[a convertRect:a.bounds toView:self],y=[b convertRect:b.bounds toView:self];
        if (fabs(x.origin.y-y.origin.y)>15) return x.origin.y<y.origin.y?NSOrderedAscending:NSOrderedDescending;
        return CGRectGetMidX(x)<CGRectGetMidX(y)?NSOrderedAscending:NSOrderedDescending;
    }];
    UIView *left=nil,*right=nil; CGFloat score=CGFLOAT_MAX;
    for (UIView *a in visible) for (UIView *b in visible) {
        CGRect ar=[a convertRect:a.bounds toView:self],br=[b convertRect:b.bounds toView:self];
        CGFloat span=CGRectGetMidX(br)-CGRectGetMidX(ar);
        if (fabs(ar.origin.y-br.origin.y)>12 || span<w*.43) continue;
        CGFloat next=fabs(ar.origin.y-h*.52);
        if (next<score) {score=next;left=a;right=b;}
    }
    _stones=[NSMutableArray array];
    if (!left || !right) {
        _status.text=@"Find a fuller Home Screen"; _subtitle.text=@"Close and choose a page with at least five app icons.";
        return;
    }
    CGRect ar=[left convertRect:left.bounds toView:self],br=[right convertRect:right.bounds toView:self];
    _start=CGPointMake(CGRectGetMidX(ar),ar.origin.y-8); _finish=CGPointMake(CGRectGetMidX(br),br.origin.y-8);
    [visible sortUsingComparator:^NSComparisonResult(UIView *a,UIView *b){
        CGRect ar=[a convertRect:a.bounds toView:self],br=[b convertRect:b.bounds toView:self];
        CGFloat da=fabs(ar.origin.y-(_start.y+8)),db=fabs(br.origin.y-(_start.y+8));
        return da<db?NSOrderedAscending:(da>db?NSOrderedDescending:NSOrderedSame);
    }];
    // These are the actual SBIconView instances. Move their transforms, not replicas.
    for (UIView *v in visible) {
        if (v==left || v==right) continue;
        WFStone *stone=[WFStone new]; stone.view=v; stone.original=v.transform; stone.slot=-1;
        [_stones addObject:stone]; if (_stones.count==3) break;
    }
    if (_stones.count!=3) { _status.text=@"More app icons needed"; _subtitle.text=@"Choose a page with at least five app icons."; return; }
    [self restart];
    NSLog(@"Wayfarer icon level start %.1f %.1f finish %.1f %.1f size %.1f %.1f",_start.x,_start.y,_finish.x,_finish.y,w,h);
    for (WFStone *stone in _stones) {
        CGRect r=[stone.view convertRect:stone.view.bounds toView:self];
        NSLog(@"Wayfarer movable %.1f %.1f",CGRectGetMidX(r),CGRectGetMidY(r));
    }
    [self setNeedsDisplay];
}
- (CGPoint)anchor:(NSInteger)i {
    CGFloat t=(i+1)/4.0;
    return CGPointMake(_start.x+(_finish.x-_start.x)*t,_start.y+(_finish.y-_start.y)*t);
}
- (void)bridge:(UIPanGestureRecognizer *)pan {
    if (_walking || _delivered) return;
    CGPoint p=[pan locationInView:self];
    if (pan.state==UIGestureRecognizerStateBegan) {
        _held=nil;
        for (WFStone *stone in _stones.reverseObjectEnumerator) {
            CGRect r=[stone.view convertRect:stone.view.bounds toView:self];
            if (CGRectContainsPoint(CGRectInset(r,-6,-6),p)) { _held=stone;break; }
        }
        if (!_held) return;
        _dragSlot=_held.slot;
        _dragOrigin=p; _dragTransform=_held.view.transform;
        _held.slot=-1; _bridged=NO; _send.enabled=NO; _send.alpha=.45;
    } else if (_held && (pan.state==UIGestureRecognizerStateChanged || pan.state==UIGestureRecognizerStateEnded)) {
        CGFloat dx=p.x-_dragOrigin.x,dy=p.y-_dragOrigin.y;
        _held.view.transform=CGAffineTransformConcat(_dragTransform,CGAffineTransformMakeTranslation(dx,dy));
        if (pan.state==UIGestureRecognizerStateEnded) {
            CGRect r=[_held.view convertRect:_held.view.bounds toView:self];
            CGPoint foot=CGPointMake(CGRectGetMidX(r),r.origin.y-8);
            for (NSInteger i=0;i<3;i++) {
                CGPoint target=[self anchor:i]; BOOL occupied=NO;
                for (WFStone *other in _stones) if (other!=_held && other.slot==i) occupied=YES;
                if (!occupied && hypot(foot.x-target.x,foot.y-target.y)<24) {
                    _held.view.transform=CGAffineTransformConcat(_held.view.transform,CGAffineTransformMakeTranslation(target.x-foot.x,target.y-foot.y));
                    _held.slot=i; break;
                }
            }
            _held=nil;
            NSInteger placed=0; for (WFStone *stone in _stones) if (stone.slot>=0) placed++;
            _bridged=placed==3; _send.enabled=_bridged; _send.alpha=_bridged?1:.45;
            _status.text=_bridged?@"A path made of apps":[NSString stringWithFormat:@"%ld of 3 icons placed",(long)placed];
            _subtitle.text=_bridged?@"You moved the real icons. Let the journey begin.":@"Drag the glowing icons onto the dotted places.";
            NSLog(@"Wayfarer icons placed %ld",(long)placed);
        }
    } else if (pan.state==UIGestureRecognizerStateCancelled || pan.state==UIGestureRecognizerStateFailed) {
        if (_held) { _held.view.transform=_dragTransform; _held.slot=_dragSlot; }
        NSInteger placed=0; for (WFStone *stone in _stones) if (stone.slot>=0) placed++;
        _bridged=placed==3; _send.enabled=_bridged; _send.alpha=_bridged?1:.45;
        _held=nil;
    }
    [self setNeedsDisplay];
}

- (void)go {
    if (_delivered) { [self restart]; return; }
    if (!_bridged || _walking) return;
    _walking=YES; _last=0; _clock.paused=NO; _send.enabled=NO; _send.alpha=.45;
    _status.text=@"On my way"; _subtitle.text=@"A tiny delivery. A new beginning.";
    self.accessibilityValue=@"walking"; NSLog(@"Wayfarer walking");
}
- (void)tick:(CADisplayLink *)link {
    if (!_walking) return;
    if (_last) _progress=MIN(1,_progress+MIN(.1,link.timestamp-_last)/6.0);
    _last=link.timestamp;
    if (_progress>=1) {
        _walking=NO; _delivered=YES; _clock.paused=YES; _gardens++;
        [[NSUserDefaults standardUserDefaults] setInteger:_gardens forKey:@"dev.mtweak.wayfarer.gardens"];
        _status.text=@"A seed delivered"; _subtitle.text=[NSString stringWithFormat:@"Your desktop has a little more life.\n%ld seeds brought home.",(long)_gardens];
        [_send setTitle:@"Another journey" forState:UIControlStateNormal]; _send.enabled=YES; _send.alpha=1;
        self.accessibilityValue=@"delivered"; NSLog(@"Wayfarer delivered gardens %ld",(long)_gardens);
    }
    [self setNeedsDisplay];
}
- (void)drawRobot:(CGPoint)p {
    CGContextRef c=UIGraphicsGetCurrentContext(); CGContextSaveGState(c);
    CGContextTranslateCTM(c,p.x,p.y);
    CGFloat phase=_walking?sin(_progress*80):0;
    // Little boots, canvas backpack, cream enamel shell and a dark faceplate.
    Line(CGPointMake(-7,-9),CGPointMake(-9+phase*3,-2),Ink(),5);
    Line(CGPointMake(7,-9),CGPointMake(9-phase*3,-2),Ink(),5);
    Fill(CGRectMake(-22,-32,12,22),5,[UIColor colorWithRed:.70 green:.46 blue:.29 alpha:1]);
    Fill(CGRectMake(-15,-32,30,24),9,[UIColor colorWithRed:.94 green:.88 blue:.73 alpha:1]);
    Line(CGPointMake(14,-26),CGPointMake(22,-19-phase*2),Gold(),4);
    Fill(CGRectMake(-20,-61,40,31),11,[UIColor colorWithRed:.98 green:.94 blue:.83 alpha:1]);
    Fill(CGRectMake(-15,-55,30,17),7,Ink());
    Fill(CGRectMake(-9,-50,4,5),2,Mint()); Fill(CGRectMake(5,-50,4,5),2,Mint());
    Line(CGPointMake(0,-61),CGPointMake(0,-69),Ink(),2);
    Fill(CGRectMake(-4,-74,8,8),4,Gold());
    if (!_delivered) { Fill(CGRectMake(16,-23,10,12),5,Gold()); Line(CGPointMake(21,-23),CGPointMake(25,-31),Mint(),3); }
    CGContextRestoreGState(c);
}
- (void)drawRect:(CGRect)rect {
    CGFloat w=self.bounds.size.width,h=self.bounds.size.height,top=MAX(self.safeAreaInsets.top,28)+63;
    [[UIColor colorWithRed:.025 green:.065 blue:.09 alpha:.12] setFill]; UIRectFill(self.bounds);
    Fill(CGRectMake(18,top,w-36,122),24,[UIColor colorWithRed:.96 green:.95 blue:.89 alpha:.98]);
    // Mark the three destination positions; the user moves real app icons here.
    for (NSInteger i=0;i<3;i++) {
        CGPoint p=[self anchor:i];
        UIBezierPath *ring=[UIBezierPath bezierPathWithRoundedRect:CGRectMake(p.x-27,p.y+8,54,54) cornerRadius:15];
        CGFloat dash[]={4,5}; [ring setLineDash:dash count:2 phase:0]; ring.lineWidth=2;
        [[UIColor colorWithRed:.56 green:.95 blue:.74 alpha:.85] setStroke]; [ring stroke];
        Text([NSString stringWithFormat:@"%ld",(long)i+1],CGRectMake(p.x-4,p.y+73,18,20),12,Ink(),YES);
    }
    // A warm halo identifies the three movable icons, which keep their labels.
    for (WFStone *stone in _stones) {
        CGRect r=[stone.view convertRect:stone.view.bounds toView:self];
        UIBezierPath *p=[UIBezierPath bezierPathWithRoundedRect:CGRectInset(r,-3,-3) cornerRadius:18];
        p.lineWidth=2; [Gold() setStroke]; [p stroke];
    }
    CGFloat x=_finish.x,y=_finish.y;
    // A destination flag above the final actual icon.
    Line(CGPointMake(x+24,y),CGPointMake(x+24,y-59),Ink(),3);
    UIBezierPath *flag=[UIBezierPath bezierPath];[flag moveToPoint:CGPointMake(x+24,y-59)];
    [flag addLineToPoint:CGPointMake(x+49,y-49)];[flag addLineToPoint:CGPointMake(x+24,y-39)];[flag closePath];[Gold() setFill];[flag fill];
    CGPoint robot=CGPointMake(_start.x+(_finish.x-_start.x)*_progress,_start.y+(_finish.y-_start.y)*_progress);
    if (_walking) robot.y-=fabs(sin(_progress*M_PI*4))*12;
    [self drawRobot:robot];
    if (_delivered || _gardens>0) {
        CGFloat px=x+42,py=y;
        Line(CGPointMake(px,py),CGPointMake(px,py-38),Mint(),4);
        Fill(CGRectMake(px-18,py-29,19,9),5,Mint()); Fill(CGRectMake(px,py-38,19,9),5,Mint());
        Fill(CGRectMake(px-7,py-49,14,14),7,Gold());
    }
    Text(@"WAYFARER  /  DESKTOP LITTLE WORLDS",CGRectMake(28,h-MAX(self.safeAreaInsets.bottom,24)-13,w-56,16),9,[UIColor colorWithWhite:1 alpha:.65],YES);
}
@end

static NSMapTable<UIWindow *,UIButton *> *launchers;
static NSMapTable<UIWindow *,WFPlay *> *games;
static NSMapTable<UIWindow *,UIWindow *> *presentations;
static void Refresh(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        UIWindowScene *ws=(UIWindowScene *)scene;
        for (UIWindow *w in ws.windows) {
            if (![NSStringFromClass(w.class) isEqualToString:@"SBHomeScreenWindow"]) continue;
            UIButton *button=[launchers objectForKey:w];
            if (!button) {
                button=[UIButton buttonWithType:UIButtonTypeSystem];
                button.backgroundColor=Ink(); button.layer.cornerRadius=18;
                [button setTitle:@"✦ Trail" forState:UIControlStateNormal]; [button setTitleColor:Mint() forState:UIControlStateNormal];
                button.titleLabel.font=[UIFont boldSystemFontOfSize:13]; button.accessibilityLabel=@"Open Wayfarer";
                __weak UIWindow *weak=w;
                __weak UIButton *weakButton=button;
                [button addAction:[UIAction actionWithHandler:^(__kindof UIAction *a){
                    UIWindow *window=weak; if (!window || [games objectForKey:window]) return;
                    UIWindow *stage=[[UIWindow alloc] initWithWindowScene:window.windowScene];
                    stage.frame=window.bounds; stage.windowLevel=UIWindowLevelStatusBar+1;
                    UIViewController *controller=[UIViewController new];
                    WFPlay *play=[[WFPlay alloc] initWithFrame:stage.bounds]; play.home=window;
                    controller.view=play; stage.rootViewController=controller;
                    __weak UIWindow *weakStage=stage;
                    play.onClose=^{
                        weakStage.hidden=YES;
                        [presentations removeObjectForKey:weak];
                        [games removeObjectForKey:weak];
                        weakButton.hidden=NO; NSLog(@"Wayfarer closed");
                    };
                    [presentations setObject:stage forKey:window];
                    [games setObject:play forKey:window]; weakButton.hidden=YES;
                    stage.hidden=NO; [play setNeedsLayout];
                }] forControlEvents:UIControlEventTouchUpInside];
                [launchers setObject:button forKey:w]; [w addSubview:button];
            }
            button.frame=CGRectMake(18,w.bounds.size.height-49,82,32);
        }
    }
}
__attribute__((constructor)) static void Start(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        launchers=[NSMapTable weakToStrongObjectsMapTable]; games=[NSMapTable weakToStrongObjectsMapTable]; presentations=[NSMapTable weakToStrongObjectsMapTable];
        [NSTimer scheduledTimerWithTimeInterval:2 repeats:YES block:^(NSTimer *timer){ Refresh(); }];
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){
            for (WFPlay *play in games.objectEnumerator.allObjects) [play leave];
        }];
        Refresh(); NSLog(@"Wayfarer loaded");
    });
}
