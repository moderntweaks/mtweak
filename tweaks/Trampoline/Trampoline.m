// SPDX-License-Identifier: MIT
// Pull real SBIconView instances to launch an original little traveller.
// SpringBoard class names observed in Carryseed. No saved icon-order edits.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

static CGFloat Clamp(CGFloat x,CGFloat lo,CGFloat hi) {return MIN(hi,MAX(lo,x));}
static UIColor *Ink(void) {return [UIColor colorWithRed:.06 green:.13 blue:.19 alpha:1];}
static UIColor *Mint(void) {return [UIColor colorWithRed:.45 green:.94 blue:.75 alpha:1];}
static UIColor *Gold(void) {return [UIColor colorWithRed:1 green:.73 blue:.25 alpha:1];}
static void Fill(CGRect r,CGFloat radius,UIColor *color) {[color setFill];[[UIBezierPath bezierPathWithRoundedRect:r cornerRadius:radius] fill];}
static void Line(CGPoint a,CGPoint b,UIColor *color,CGFloat width) {
    UIBezierPath *p=[UIBezierPath bezierPath];[p moveToPoint:a];[p addLineToPoint:b];p.lineWidth=width;p.lineCapStyle=kCGLineCapRound;[color setStroke];[p stroke];
}
static void Collect(UIView *v,NSMutableArray *icons) {
    if (v.hidden || v.alpha<.3) return;
    if ([NSStringFromClass(v.class) isEqualToString:@"SBIconView"]) { [icons addObject:v];return; }
    for (UIView *s in v.subviews) Collect(s,icons);
}
static CGPoint Launch(CGPoint drag) {return CGPointMake(Clamp(-drag.x*5.5,-330,330),-Clamp(drag.y*7,0,510));}
static const CGFloat Gravity=500;

@interface MTBPlatform : NSObject
@property (weak) UIView *view;
@property CGAffineTransform original;
@property CGPoint offset,velocity;
@property CGFloat compression,compressionVelocity;
@end
@implementation MTBPlatform
@end

@interface MTBPlay : UIView
@property (weak) UIWindow *home;
@property NSMutableArray<MTBPlatform *> *platforms;
@property NSHashTable<UIView *> *unclipped;
@property CADisplayLink *clock;
@property CFTimeInterval last;
@property CGSize prepared;
@property CGPoint dragStart,drag,position,velocity;
@property NSInteger checkpoint,mode,attempts;
@property CGFloat flightTime,recoveryTime,landTime;
@property BOOL pulling;
@property UILabel *hint,*detail;
@property UIButton *close,*again;
@property (copy) void (^onClose)(void);
@end
@implementation MTBPlay
- (UIButton *)button:(NSString *)title selector:(SEL)selector {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];[b setTitle:title forState:UIControlStateNormal];[b setTitleColor:Mint() forState:UIControlStateNormal];
    b.backgroundColor=Ink();b.titleLabel.font=[UIFont boldSystemFontOfSize:13];b.layer.cornerRadius=17;
    [b addTarget:self action:selector forControlEvents:UIControlEventTouchUpInside];[self addSubview:b];return b;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor;self.opaque=NO;self.multipleTouchEnabled=NO;
        _unclipped=[NSHashTable weakObjectsHashTable];
        _hint=[UILabel new];_hint.font=[UIFont boldSystemFontOfSize:14];_hint.textColor=UIColor.whiteColor;
        _hint.backgroundColor=Ink();_hint.layer.cornerRadius=17;_hint.clipsToBounds=YES;_hint.textAlignment=NSTextAlignmentCenter;[self addSubview:_hint];
        _detail=[UILabel new];_detail.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];_detail.textColor=Ink();
        _detail.backgroundColor=[UIColor colorWithWhite:1 alpha:.92];_detail.layer.cornerRadius=14;_detail.clipsToBounds=YES;_detail.textAlignment=NSTextAlignmentCenter;[self addSubview:_detail];
        _close=[self button:@"Close" selector:@selector(leave)];_again=[self button:@"Try again" selector:@selector(restart)];
        _clock=[CADisplayLink displayLinkWithTarget:self selector:@selector(step:)];_clock.preferredFramesPerSecond=30;
        [_clock addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];_clock.paused=YES;
    } return self;
}
- (void)restoreIcons {
    for (MTBPlatform *p in _platforms) {p.view.transform=p.original;p.offset=p.velocity=CGPointZero;p.compression=p.compressionVelocity=0;}
}
- (void)leave {
    [self restoreIcons];for (UIView *v in _unclipped) v.clipsToBounds=YES;[_unclipped removeAllObjects];
    [_clock invalidate];_clock=nil;[self removeFromSuperview];if (_onClose) _onClose();NSLog(@"Trampoline closed and restored %lu icons",(unsigned long)_platforms.count);
}
- (CGPoint)foot:(NSInteger)index {
    if (index<0 || index>=_platforms.count) return CGPointZero;
    UIView *view=_platforms[index].view;CGRect r=[view convertRect:view.bounds toView:self];
    return CGPointMake(CGRectGetMidX(r),CGRectGetMinY(r)-2);
}
- (void)ready {
    _hint.text=[NSString stringWithFormat:@"BOUNCE  ·  Hop %ld of 2",(long)_checkpoint+1];
    _detail.text=@"Pull the glowing icon down and left. Let go.";
    self.accessibilityValue=[NSString stringWithFormat:@"ready %ld",(long)_checkpoint];
}
- (void)restart {
    [self restoreIcons];_checkpoint=0;_mode=0;_pulling=NO;_drag=CGPointZero;_clock.paused=YES;_last=0;
    _position=[self foot:0];[self ready];[self setNeedsDisplay];NSLog(@"Trampoline ready checkpoint 0");
}
- (void)layoutSubviews {
    [super layoutSubviews];CGFloat w=self.bounds.size.width,h=self.bounds.size.height,top=MAX(28,self.safeAreaInsets.top)+10;
    _hint.frame=CGRectMake(18,top,MIN(230,w-110),34);_close.frame=CGRectMake(w-86,top,68,34);
    _detail.frame=CGRectMake(18,top+45,w-36,34);_again.frame=CGRectMake(w-110,h-55,92,34);
    if (CGSizeEqualToSize(_prepared,self.bounds.size) && _platforms.count==3) return;
    [self restoreIcons];_prepared=self.bounds.size;
    NSMutableArray<UIView *> *all=[NSMutableArray array],*visible=[NSMutableArray array];if (_home) Collect(_home,all);
    for (UIView *v in all) {
        BOOL shown=YES;for (UIView *a=v;a;a=a.superview) if (a.hidden || a.alpha<.3) {shown=NO;break;}
        CGRect r=[v convertRect:v.bounds toView:self];
        if (shown && r.size.width>28 && r.size.width<110 && CGRectGetMidX(r)>28 && CGRectGetMidX(r)<w-95 && r.origin.y>top+125 && CGRectGetMaxY(r)<h-90) [visible addObject:v];
    }
    NSArray<UIView *> *best=nil;CGFloat score=CGFLOAT_MAX;
    for (UIView *candidate in visible) {
        CGRect cr=[candidate convertRect:candidate.bounds toView:self];NSMutableArray<UIView *> *row=[NSMutableArray array];
        for (UIView *v in visible) {CGRect r=[v convertRect:v.bounds toView:self];if (fabs(r.origin.y-cr.origin.y)<12) [row addObject:v];}
        if (row.count<3) continue;
        [row sortUsingComparator:^NSComparisonResult(UIView *a,UIView *b){CGFloat x=[a convertRect:a.bounds toView:self].origin.x,y=[b convertRect:b.bounds toView:self].origin.x;return x<y?NSOrderedAscending:x>y?NSOrderedDescending:NSOrderedSame;}];
        CGFloat next=fabs(cr.origin.y-h*.53);if (next<score) {score=next;best=row;}
    }
    _platforms=[NSMutableArray array];
    if (!best) {_hint.text=@"A few more icons, please";_detail.text=@"Choose a Home Screen row with three app icons.";return;}
    NSArray *chosen=@[best.firstObject,best[(best.count-1)/2],best.lastObject];
    for (UIView *v in chosen) {
        MTBPlatform *p=[MTBPlatform new];p.view=v;p.original=v.transform;[_platforms addObject:p];
        for (UIView *a=v.superview;a && ![a isKindOfClass:UIWindow.class];a=a.superview) if (a.clipsToBounds) {[_unclipped addObject:a];a.clipsToBounds=NO;}
    }
    [self restart];
    for (NSInteger i=0;i<3;i++) {UIView *v=_platforms[i].view;CGRect r=[v convertRect:v.bounds toView:self];CGPoint foot=[self foot:i];
        NSLog(@"Trampoline platform %ld centre %.1f %.1f foot %.1f %.1f",(long)i,CGRectGetMidX(r),CGRectGetMidY(r),foot.x,foot.y);}
}
- (void)apply:(MTBPlatform *)p {
    CGAffineTransform t=CGAffineTransformTranslate(p.original,p.offset.x,p.offset.y);
    p.view.transform=CGAffineTransformScale(t,1+p.compression*.36,1-p.compression*.62);
}
- (BOOL)predict:(CGPoint *)landing {
    if (_checkpoint>=2) return NO;
    CGPoint start=[self foot:_checkpoint],v=Launch(_drag),target=[self foot:_checkpoint+1];
    CGFloat d=v.y*v.y-2*Gravity*(start.y-target.y);
    if (d<0) return NO;CGFloat t=(-v.y+sqrt(d))/Gravity;
    if (t<=.1) return NO;CGFloat x=start.x+v.x*t;
    if (landing) *landing=CGPointMake(x,target.y);
    UIView *next=_platforms[_checkpoint+1].view;CGRect r=[next convertRect:next.bounds toView:self];
    return fabs(x-target.x)<r.size.width*.43;
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_platforms.count!=3 || _mode!=0) return;
    UIView *view=_platforms[_checkpoint].view;CGRect r=[view convertRect:view.bounds toView:self];CGPoint p=[touches.anyObject locationInView:self];
    if (!CGRectContainsPoint(CGRectInset(r,-10,-10),p)) return;
    _pulling=YES;_dragStart=p;_drag=CGPointZero;_clock.paused=NO;_last=0;
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!_pulling) return;
    CGPoint p=[touches.anyObject locationInView:self];_drag=CGPointMake(Clamp(p.x-_dragStart.x,-65,65),Clamp(p.y-_dragStart.y,0,75));
    MTBPlatform *platform=_platforms[_checkpoint];platform.offset=CGPointMake(_drag.x*.35,_drag.y*.65);
    platform.compression=MIN(.50,_drag.y/145);platform.velocity=CGPointZero;platform.compressionVelocity=0;[self apply:platform];
    _position=[self foot:_checkpoint];
    _detail.text=[self predict:NULL]?@"Good aim. Release to jump!":@"Pull down and sideways to line up the dots.";
    [self setNeedsDisplay];
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!_pulling) return;_pulling=NO;
    if (_drag.y<12) {_detail.text=@"A little more pull. Try again.";[self setNeedsDisplay];return;}
    _position=[self foot:_checkpoint];_velocity=Launch(_drag);_flightTime=0;_mode=1;_attempts++;
    _hint.text=@"Away we go!";_detail.text=@"Land on the next glowing app icon.";self.accessibilityValue=@"flying";
    NSLog(@"Trampoline launch %ld from %.1f %.1f velocity %.1f %.1f",(long)_checkpoint,_position.x,_position.y,_velocity.x,_velocity.y);
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {if (!_pulling) return;_pulling=NO;_drag=CGPointZero;[self ready];}
- (void)step:(CADisplayLink *)link {
    if (!_last) {_last=link.timestamp;return;}CGFloat dt=MIN(.05,link.timestamp-_last);_last=link.timestamp;
    BOOL springing=NO;
    for (MTBPlatform *p in _platforms) {
        if (_pulling && p==_platforms[_checkpoint]) continue;
        for (int i=0;i<3;i++) {CGFloat s=dt/3;
            p.velocity=CGPointMake(p.velocity.x+(-180*p.offset.x-19*p.velocity.x)*s,p.velocity.y+(-180*p.offset.y-19*p.velocity.y)*s);
            p.offset=CGPointMake(p.offset.x+p.velocity.x*s,p.offset.y+p.velocity.y*s);
            p.compressionVelocity+=(-210*p.compression-19*p.compressionVelocity)*s;p.compression+=p.compressionVelocity*s;
        }
        if (hypot(p.offset.x,p.offset.y)<.02 && hypot(p.velocity.x,p.velocity.y)<.1 && fabs(p.compression)<.001) {p.offset=p.velocity=CGPointZero;p.compression=p.compressionVelocity=0;}
        else springing=YES;
        [self apply:p];
    }
    if (_mode==1) {
        CGPoint old=_position;_position=CGPointMake(_position.x+_velocity.x*dt,_position.y+_velocity.y*dt+.5*Gravity*dt*dt);_velocity=CGPointMake(_velocity.x,_velocity.y+Gravity*dt);_flightTime+=dt;
        if (_velocity.y>0) for (NSInteger i=0;i<3;i++) {
            CGPoint target=[self foot:i];UIView *v=_platforms[i].view;CGRect r=[v convertRect:v.bounds toView:self];
            if (old.y<=target.y && _position.y>=target.y && fabs(_position.x-target.x)<r.size.width*.43) {
                if (i==_checkpoint+1) {
                    _checkpoint=i;_mode=i==2?4:2;_landTime=0;_position=target;
                    MTBPlatform *p=_platforms[i];p.offset=CGPointMake(0,7);p.compression=.35;p.compressionVelocity=1.2;springing=YES;[self apply:p];_position=[self foot:i];
                    _hint.text=i==2?@"Seed delivered!":@"Nice landing!";_detail.text=i==2?@"Three real icons. Two spring-loaded jumps.":@"One more jump. Pull this icon down and left.";
                    self.accessibilityValue=i==2?@"delivered":@"landed";NSLog(@"Trampoline landed checkpoint %ld",(long)i);break;
                } else if (i==_checkpoint) {_mode=2;_landTime=0;_detail.text=@"More distance next time.";break;}
            }
        }
        if (_mode==1 && (_position.y>self.bounds.size.height+60 || _flightTime>5 || _position.x < -70 || _position.x>self.bounds.size.width+70)) {
            _mode=3;_recoveryTime=0;_hint.text=@"A soft way back";_detail.text=@"Your last icon is still here. Try another pull.";
            NSLog(@"Trampoline recovery checkpoint %ld",(long)_checkpoint);
        }
    } else if (_mode==3) {
        _recoveryTime+=dt;CGPoint target=[self foot:_checkpoint];CGFloat t=MIN(1,_recoveryTime/1.2);
        _position=CGPointMake(target.x,target.y-170*(1-t));
        if (t>=1) {_mode=0;[self ready];NSLog(@"Trampoline recovered checkpoint %ld",(long)_checkpoint);}
    } else if (_mode==2) {
        _landTime+=dt;_position=[self foot:_checkpoint];if (_landTime>.6) {_mode=0;[self ready];}
    } else if (_mode==0 || _mode==4) _position=[self foot:_checkpoint];
    if (_mode==0 && !_pulling && !springing) {_clock.paused=YES;_last=0;}
    if (_mode==4 && !springing) {_clock.paused=YES;_last=0;}
    [self setNeedsDisplay];
}
- (void)drawRobot:(CGPoint)p {
    CGContextRef c=UIGraphicsGetCurrentContext();CGContextSaveGState(c);CGContextTranslateCTM(c,p.x,p.y);
    CGContextScaleCTM(c,.72,.72*(_pulling?1-.18*Clamp(_drag.y/75,0,1):1));if (_mode==1) CGContextRotateCTM(c,Clamp(_velocity.x*.0007,-.18,.18));
    CGFloat stride=_mode==1?sin(_flightTime*15)*3:0;
    Line(CGPointMake(-7,-9),CGPointMake(-9+stride,-2),Ink(),5);Line(CGPointMake(7,-9),CGPointMake(9-stride,-2),Ink(),5);
    Fill(CGRectMake(-22,-32,12,22),5,[UIColor colorWithRed:.7 green:.46 blue:.29 alpha:1]);
    Fill(CGRectMake(-15,-32,30,24),9,[UIColor colorWithRed:.98 green:.91 blue:.75 alpha:1]);
    Line(CGPointMake(14,-26),CGPointMake(23,-20),Gold(),4);
    Fill(CGRectMake(-20,-61,40,31),11,[UIColor colorWithRed:.99 green:.96 blue:.84 alpha:1]);Fill(CGRectMake(-15,-55,30,17),7,Ink());
    Fill(CGRectMake(-9,-50,4,5),2,Mint());Fill(CGRectMake(5,-50,4,5),2,Mint());
    Line(CGPointMake(0,-61),CGPointMake(0,-69),Ink(),2);Fill(CGRectMake(-4,-74,8,8),4,Gold());
    if (_mode!=4) {Fill(CGRectMake(17,-24,10,12),5,Gold());Line(CGPointMake(22,-24),CGPointMake(26,-32),Mint(),3);}
    CGContextRestoreGState(c);
    if (_mode==3) {
        UIBezierPath *canopy=[UIBezierPath bezierPathWithArcCenter:CGPointMake(p.x,p.y-75) radius:32 startAngle:M_PI endAngle:0 clockwise:YES];[canopy closePath];[Mint() setFill];[canopy fill];
        Line(CGPointMake(p.x-32,p.y-75),CGPointMake(p.x-13,p.y-25),Ink(),1);Line(CGPointMake(p.x+32,p.y-75),CGPointMake(p.x+13,p.y-25),Ink(),1);
    }
}
- (void)drawRect:(CGRect)rect {
    if (_platforms.count!=3) return;
    for (NSInteger i=0;i<3;i++) {
        UIView *v=_platforms[i].view;CGRect r=[v convertRect:v.bounds toView:self];
        UIBezierPath *ring=[UIBezierPath bezierPathWithRoundedRect:CGRectInset(r,-4,-4) cornerRadius:18];ring.lineWidth=i==_checkpoint?3:2;
        [(i==_checkpoint?Mint():i==_checkpoint+1?Gold():[UIColor colorWithWhite:1 alpha:.6]) setStroke];[ring stroke];
        NSString *label=i==0?@"START":i==2?@"HOME":@"NEXT";
        [label drawAtPoint:CGPointMake(CGRectGetMidX(r)-18,CGRectGetMaxY(r)+5) withAttributes:@{NSFontAttributeName:[UIFont boldSystemFontOfSize:9],NSForegroundColorAttributeName:Ink()}];
    }
    if (_pulling) {
        CGPoint v=Launch(_drag),p=[self foot:_checkpoint];BOOL good=[self predict:NULL];
        for (CGFloat t=.08;t<1.75;t+=.08) {
            CGPoint dot=CGPointMake(p.x+v.x*t,p.y+v.y*t+.5*Gravity*t*t);
            if (dot.y>self.bounds.size.height-50 || dot.x<10 || dot.x>self.bounds.size.width-10) break;
            Fill(CGRectMake(dot.x-2,dot.y-2,4,4),2,good?Mint():Gold());
            if (t>.2 && dot.y>[self foot:_checkpoint+1].y) break;
        }
    }
    if (_mode==1) {
        for (int i=1;i<5;i++) {CGPoint p=CGPointMake(_position.x-_velocity.x*.022*i,_position.y-_velocity.y*.022*i);
            Fill(CGRectMake(p.x-2,p.y-2,4,4),2,[UIColor colorWithRed:.4 green:.9 blue:.7 alpha:.3/i]);}
    }
    CGPoint end=[self foot:2];Line(CGPointMake(end.x+24,end.y),CGPointMake(end.x+24,end.y-47),Ink(),2);
    UIBezierPath *flag=[UIBezierPath bezierPath];[flag moveToPoint:CGPointMake(end.x+24,end.y-47)];[flag addLineToPoint:CGPointMake(end.x+45,end.y-38)];[flag addLineToPoint:CGPointMake(end.x+24,end.y-29)];[flag closePath];[Gold() setFill];[flag fill];
    [self drawRobot:_position];
    if (_mode==4) {CGFloat x=end.x+44,y=end.y;Line(CGPointMake(x,y),CGPointMake(x,y-30),Mint(),3);Fill(CGRectMake(x-13,y-24,14,7),4,Mint());Fill(CGRectMake(x,y-32,14,7),4,Mint());Fill(CGRectMake(x-5,y-40,10,10),5,Gold());}
}
@end

static NSMapTable<UIWindow *,UIButton *> *buttons;
static NSMapTable<UIWindow *,MTBPlay *> *fields;
static NSMapTable<UIWindow *,UIWindow *> *stages;
static void Refresh(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *home in ((UIWindowScene *)scene).windows) {
            if (home.hidden || ![NSStringFromClass(home.class) isEqualToString:@"SBHomeScreenWindow"]) continue;
            UIButton *button=[buttons objectForKey:home];
            if (!button) {
                button=[UIButton buttonWithType:UIButtonTypeSystem];
                [button setTitle:@"↗ Bounce" forState:UIControlStateNormal];[button setTitleColor:Mint() forState:UIControlStateNormal];
                button.titleLabel.font=[UIFont boldSystemFontOfSize:13];button.backgroundColor=[UIColor colorWithRed:.025 green:.075 blue:.12 alpha:.95];button.layer.cornerRadius=16;
                __weak UIWindow *weakHome=home;__weak UIButton *weakButton=button;
                [button addAction:[UIAction actionWithHandler:^(__kindof UIAction *action){
                    UIWindow *h=weakHome;if (!h || [fields objectForKey:h]) return;
                    UIWindow *stage=[[UIWindow alloc] initWithWindowScene:h.windowScene];stage.frame=h.bounds;stage.windowLevel=UIWindowLevelStatusBar+1;
                    UIViewController *controller=[UIViewController new];MTBPlay *field=[[MTBPlay alloc] initWithFrame:stage.bounds];
                    field.home=h;controller.view=field;stage.rootViewController=controller;__weak UIWindow *weakStage=stage;
                    field.onClose=^{weakStage.hidden=YES;[stages removeObjectForKey:weakHome];[fields removeObjectForKey:weakHome];weakButton.hidden=NO;NSLog(@"Trampoline closed");};
                    [fields setObject:field forKey:h];[stages setObject:stage forKey:h];weakButton.hidden=YES;stage.hidden=NO;
                }] forControlEvents:UIControlEventTouchUpInside];
                [buttons setObject:button forKey:home];[home addSubview:button];
            }
            button.frame=CGRectMake(18,home.bounds.size.height-49,105,32);
        }
    }
}
__attribute__((constructor)) static void Start(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        buttons=[NSMapTable weakToStrongObjectsMapTable];fields=[NSMapTable weakToStrongObjectsMapTable];stages=[NSMapTable weakToStrongObjectsMapTable];
        [NSTimer scheduledTimerWithTimeInterval:2 repeats:YES block:^(NSTimer *timer){Refresh();}];
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){for (MTBPlay *f in fields.objectEnumerator.allObjects) [f leave];}];
        Refresh();NSLog(@"Trampoline loaded");
    });
}
