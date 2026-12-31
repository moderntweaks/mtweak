// SPDX-License-Identifier: MIT
// An interactive gravity well for real SpringBoard icon views. No icon replicas.
// Class names observed in Carryseed. The saved Home Screen arrangement is untouched.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

static CGFloat Clamp(CGFloat n,CGFloat a,CGFloat b) { return MIN(b,MAX(a,n)); }
static CGPoint Plus(CGPoint a,CGPoint b) { return CGPointMake(a.x+b.x,a.y+b.y); }
static CGPoint Scale(CGPoint a,CGFloat s) { return CGPointMake(a.x*s,a.y*s); }
static UIColor *Cyan(CGFloat a) { return [UIColor colorWithRed:.36 green:.94 blue:1 alpha:a]; }
static void Stroke(CGPoint a,CGPoint b,UIColor *color,CGFloat width) {
    UIBezierPath *p=[UIBezierPath bezierPath]; [p moveToPoint:a];[p addLineToPoint:b];
    p.lineWidth=width;p.lineCapStyle=kCGLineCapRound;[color setStroke];[p stroke];
}
static void FindIcons(UIView *view,NSMutableArray *icons) {
    if (view.hidden || view.alpha<.2) return;
    if ([NSStringFromClass(view.class) isEqualToString:@"SBIconView"]) { [icons addObject:view];return; }
    for (UIView *v in view.subviews) FindIcons(v,icons);
}
@interface GWBody : NSObject
@property (weak) UIView *view;
@property CGAffineTransform original;
@property CGPoint home,position,velocity;
@property CGFloat radius,angle,spin,scaleFactor;
@property NSMutableArray<NSValue *> *trail;
@end
@implementation GWBody
@end

@interface GWField : UIView
@property NSMutableArray<GWBody *> *bodies;
@property NSHashTable<UIView *> *unclipped;
@property CADisplayLink *clock;
@property CGPoint centerPoint;
@property BOOL held;
@property NSInteger phase;
@property CGFloat elapsed,heldFor;
@property CFTimeInterval last;
@property CGSize prepared;
@property UIButton *close;
@property UILabel *hint;
@property (copy) void (^onClose)(void);
@end
@implementation GWField
- (instancetype)initWithFrame:(CGRect)rect {
    if ((self=[super initWithFrame:rect])) {
        self.backgroundColor=UIColor.clearColor;self.opaque=NO;self.multipleTouchEnabled=NO;
        _hint=[UILabel new];_hint.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        _hint.textColor=UIColor.whiteColor;_hint.textAlignment=NSTextAlignmentCenter;
        _hint.backgroundColor=[UIColor colorWithRed:.04 green:.09 blue:.14 alpha:.9];
        _hint.layer.cornerRadius=17;_hint.clipsToBounds=YES;
        _hint.text=@"Hold · pull · release";[self addSubview:_hint];
        _close=[UIButton buttonWithType:UIButtonTypeSystem];[_close setTitle:@"Close" forState:UIControlStateNormal];
        [_close setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        _close.backgroundColor=[UIColor colorWithRed:.04 green:.09 blue:.14 alpha:.9];_close.layer.cornerRadius=17;
        [_close addTarget:self action:@selector(leave) forControlEvents:UIControlEventTouchUpInside];[self addSubview:_close];
        _clock=[CADisplayLink displayLinkWithTarget:self selector:@selector(step:)];
        [_clock addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        _clock.preferredFramesPerSecond=30;_clock.paused=YES;
        _unclipped=[NSHashTable weakObjectsHashTable];
    } return self;
}
- (void)restore {
    for (GWBody *body in _bodies) {
        body.view.transform=body.original;body.position=body.home;body.velocity=CGPointZero;body.angle=0;body.scaleFactor=1;
        [body.trail removeAllObjects];
    }
    for (UIView *v in _unclipped) v.clipsToBounds=YES;
    [_unclipped removeAllObjects];
    _phase=0;_held=NO;_clock.paused=YES;_last=0;
    _hint.text=@"Hold · pull · release";[self setNeedsDisplay];
    NSLog(@"GravityWell restored %lu icons",(unsigned long)_bodies.count);
}
- (void)leave { [self restore];[_clock invalidate];_clock=nil;[self removeFromSuperview];if (_onClose) _onClose(); }
- (void)layoutSubviews {
    [super layoutSubviews];CGFloat w=self.bounds.size.width,top=MAX(28,self.safeAreaInsets.top)+10;
    _hint.frame=CGRectMake(18,top,MIN(235,w-110),34);_close.frame=CGRectMake(w-86,top,68,34);
    if (CGSizeEqualToSize(_prepared,self.bounds.size) && _bodies.count) return;
    [self restore];_prepared=self.bounds.size;_bodies=[NSMutableArray array];
    NSMutableArray<UIView *> *icons=[NSMutableArray array];
    for (UIWindow *window in self.window.windowScene.windows) {
        NSString *kind=NSStringFromClass(window.class);
        if (!window.hidden && ([kind isEqualToString:@"SBHomeScreenWindow"] || [kind isEqualToString:@"SBFloatingDockWindow"])) FindIcons(window,icons);
    }
    for (UIView *view in icons) {
        BOOL visible=YES;for (UIView *a=view;a;a=a.superview) if (a.hidden || a.alpha<.2) {visible=NO;break;}
        CGRect r=[view convertRect:view.bounds toView:self];
        if (!visible || r.size.width<24 || r.size.width>140 || r.size.height>150 || !CGRectContainsPoint(CGRectInset(self.bounds,12,55),CGPointMake(CGRectGetMidX(r),CGRectGetMidY(r)))) continue;
        GWBody *body=[GWBody new];body.view=view;body.original=view.transform;
        body.home=body.position=CGPointMake(CGRectGetMidX(r),CGRectGetMidY(r));
        body.radius=Clamp(r.size.width*.50,22,38);body.scaleFactor=1;body.trail=[NSMutableArray array];
        body.spin=(_bodies.count%2?1:-1)*(.6+fmod(_bodies.count*.31,1));[_bodies addObject:body];
    }
    _hint.text=_bodies.count?@"Hold · pull · release":@"Choose a page with app icons";
    NSLog(@"GravityWell ready %lu real icons %.0fx%.0f",(unsigned long)_bodies.count,self.bounds.size.width,self.bounds.size.height);
}
- (void)unclip {
    for (GWBody *body in _bodies) for (UIView *v=body.view.superview;v && ![v isKindOfClass:UIWindow.class];v=v.superview)
        if (v.clipsToBounds) {[_unclipped addObject:v];v.clipsToBounds=NO;}
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (!_bodies.count) return;
    _centerPoint=[touches.anyObject locationInView:self];_held=YES;_phase=1;_heldFor=0;_elapsed=0;
    _hint.text=@"Pulling the whole desktop";[self unclip];_clock.paused=NO;_last=0;
    NSLog(@"GravityWell pull %.0f %.0f",_centerPoint.x,_centerPoint.y);
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    if (_held) _centerPoint=[touches.anyObject locationInView:self];
}
- (void)releaseWell {
    if (!_held) return;
    _held=NO;_phase=2;_elapsed=0;_hint.text=@"Let go. Watch them fly.";
    CGFloat strength=Clamp(_heldFor/.8,.25,1);
    for (GWBody *body in _bodies) {
        CGPoint d=Plus(body.position,Scale(_centerPoint,-1));CGFloat distance=MAX(1,hypot(d.x,d.y));
        CGPoint unit=Scale(d,1/distance);
        body.velocity=Plus(Scale(body.velocity,.45),Scale(unit,250+strength*260));
    }
    NSLog(@"GravityWell release after %.2fs",_heldFor);
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { [self releaseWell]; }
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { [self restore]; }
- (void)step:(CADisplayLink *)link {
    if (!_last) {_last=link.timestamp;return;}
    CGFloat dt=MIN(.04,link.timestamp-_last);_last=link.timestamp;_elapsed+=dt;
    if (_held) _heldFor+=dt;
    if (_phase==2 && _elapsed>1.6) {_phase=3;_elapsed=0;_hint.text=@"Finding their way home";}
    BOOL settled=YES;
    // Fixed substeps keep the spring and icon collisions stable during a slow frame.
    for (NSInteger sub=0;sub<2;sub++) {
        CGFloat step=dt/2;
        for (GWBody *body in _bodies) {
            CGPoint acceleration=CGPointZero;
            if (_phase==1) {
                CGPoint d=Plus(_centerPoint,Scale(body.position,-1));CGFloat dist=MAX(1,hypot(d.x,d.y));
                CGPoint tangent=CGPointMake(-d.y/dist,d.x/dist);
                CGFloat ramp=Clamp(_heldFor/.45,0,1),orbit=150+fmod(body.home.x+body.home.y,80);
                acceleration=Plus(Scale(d,5.8*ramp),Scale(tangent,orbit*3.2*ramp));
                acceleration=Plus(acceleration,Scale(body.velocity,-3.2));
                if (dist<38) acceleration=Plus(acceleration,Scale(d,-(38-dist)*2));
            } else if (_phase==2) acceleration=Scale(body.velocity,-.7);
            else if (_phase==3) {
                CGPoint d=Plus(body.home,Scale(body.position,-1));
                acceleration=Plus(Scale(d,23),Scale(body.velocity,-9));
            }
            body.velocity=Plus(body.velocity,Scale(acceleration,step));
            CGFloat speed=hypot(body.velocity.x,body.velocity.y);if (speed>680) body.velocity=Scale(body.velocity,680/speed);
            body.position=Plus(body.position,Scale(body.velocity,step));
            CGFloat margin=body.radius*1.4+5;
            CGFloat loX=margin,hiX=self.bounds.size.width-margin;
            CGFloat loY=MAX(90,self.safeAreaInsets.top+60),hiY=self.bounds.size.height-margin-20;
            if (_phase!=3) {
                if (body.position.x<loX) {body.position=CGPointMake(loX,body.position.y);body.velocity=CGPointMake(fabs(body.velocity.x)*.75,body.velocity.y);}
                if (body.position.x>hiX) {body.position=CGPointMake(hiX,body.position.y);body.velocity=CGPointMake(-fabs(body.velocity.x)*.75,body.velocity.y);}
                if (body.position.y<loY) {body.position=CGPointMake(body.position.x,loY);body.velocity=CGPointMake(body.velocity.x,fabs(body.velocity.y)*.75);}
                if (body.position.y>hiY) {body.position=CGPointMake(body.position.x,hiY);body.velocity=CGPointMake(body.velocity.x,-fabs(body.velocity.y)*.75);}
            }
        }
        if (_phase!=3) for (NSUInteger i=0;i<_bodies.count;i++) for (NSUInteger j=i+1;j<_bodies.count;j++) {
            GWBody *a=_bodies[i],*b=_bodies[j];CGPoint d=Plus(b.position,Scale(a.position,-1));CGFloat len=hypot(d.x,d.y),gap=a.radius+b.radius;
            if (len<gap && len>.01) {
                CGPoint n=Scale(d,1/len),push=Scale(n,(gap-len)*.5);
                a.position=Plus(a.position,Scale(push,-1));b.position=Plus(b.position,push);
                CGFloat closing=(b.velocity.x-a.velocity.x)*n.x+(b.velocity.y-a.velocity.y)*n.y;
                if (closing<0) {a.velocity=Plus(a.velocity,Scale(n,closing*.65));b.velocity=Plus(b.velocity,Scale(n,-closing*.65));}
            }
        }
    }
    for (GWBody *body in _bodies) {
        CGPoint offset=Plus(body.position,Scale(body.home,-1));
        CGFloat desired=_phase==3?0:Clamp(body.velocity.x*.0025,-.7,.7)+body.spin*sin(_elapsed*2)*.15;
        body.angle+=(desired-body.angle)*MIN(1,dt*8);
        CGAffineTransform transform=CGAffineTransformTranslate(body.original,offset.x,offset.y);
        CGFloat distance=hypot(body.position.x-_centerPoint.x,body.position.y-_centerPoint.y);
        CGFloat targetScale=_phase==1?.74+.26*Clamp(distance/360,0,1):1;
        body.scaleFactor+=(targetScale-body.scaleFactor)*MIN(1,dt*7);
        transform=CGAffineTransformRotate(transform,body.angle);
        body.view.transform=CGAffineTransformScale(transform,body.scaleFactor,body.scaleFactor);
        [body.trail addObject:[NSValue valueWithCGPoint:body.position]];if (body.trail.count>7) [body.trail removeObjectAtIndex:0];
        if (hypot(offset.x,offset.y)>.5 || hypot(body.velocity.x,body.velocity.y)>1) settled=NO;
    }
    if (_phase==3 && (settled || _elapsed>4.5)) [self restore];
    [self setNeedsDisplay];
}
- (void)drawRect:(CGRect)rect {
    if (!_phase) return;
    CGFloat fade=_phase==3?MAX(0,1-_elapsed/1.4):1;
    for (GWBody *body in _bodies) for (NSUInteger i=1;i<body.trail.count;i++)
        Stroke(body.trail[i-1].CGPointValue,body.trail[i].CGPointValue,Cyan(.08*i/body.trail.count*fade),2);
    CGFloat radius=_phase==2?22+_elapsed*130:40+MIN(1,_heldFor)*15;
    CGFloat alpha=(_phase==1?.9:.5)*fade;
    CGPoint p=_centerPoint;
    for (NSInteger i=14;i>0;i--) {
        CGFloat r=radius+i*4;UIBezierPath *glow=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(p.x-r,p.y-r,r*2,r*2)];
        [[UIColor colorWithRed:.08 green:.6 blue:.95 alpha:.013*alpha] setFill];[glow fill];
    }
    CGContextRef c=UIGraphicsGetCurrentContext();CGContextSaveGState(c);CGContextTranslateCTM(c,p.x,p.y);
    CGContextRotateCTM(c,_heldFor*.7+_elapsed*.7);
    for (NSInteger i=0;i<3;i++) {
        CGFloat r=radius+i*14;UIBezierPath *arc=[UIBezierPath bezierPathWithArcCenter:CGPointZero radius:r startAngle:i*1.7 endAngle:i*1.7+4.2 clockwise:YES];
        arc.lineWidth=i?1.2:2.2;[Cyan(alpha*(1-i*.2)) setStroke];[arc stroke];
    }
    if (_phase==1) {
        UIBezierPath *disk=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(-15,-15,30,30)];
        [[UIColor colorWithRed:.015 green:.035 blue:.07 alpha:.96] setFill];[disk fill];
        disk.lineWidth=1.5;[Cyan(.9) setStroke];[disk stroke];
        UIBezierPath *dot=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(-3,-3,6,6)];[UIColor.whiteColor setFill];[dot fill];
    }
    CGContextRestoreGState(c);
}
@end

static NSMapTable<UIWindow *,UIButton *> *buttons;
static NSMapTable<UIWindow *,GWField *> *fields;
static NSMapTable<UIWindow *,UIWindow *> *stages;
static void Refresh(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *home in ((UIWindowScene *)scene).windows) {
            if (home.hidden || ![NSStringFromClass(home.class) isEqualToString:@"SBHomeScreenWindow"]) continue;
            UIButton *button=[buttons objectForKey:home];
            if (!button) {
                button=[UIButton buttonWithType:UIButtonTypeSystem];
                [button setTitle:@"◎ Gravity" forState:UIControlStateNormal];[button setTitleColor:Cyan(1) forState:UIControlStateNormal];
                button.titleLabel.font=[UIFont boldSystemFontOfSize:13];button.backgroundColor=[UIColor colorWithRed:.025 green:.075 blue:.12 alpha:.95];button.layer.cornerRadius=16;
                __weak UIWindow *weakHome=home;__weak UIButton *weakButton=button;
                [button addAction:[UIAction actionWithHandler:^(__kindof UIAction *action){
                    UIWindow *h=weakHome;if (!h || [fields objectForKey:h]) return;
                    UIWindow *stage=[[UIWindow alloc] initWithWindowScene:h.windowScene];stage.frame=h.bounds;stage.windowLevel=UIWindowLevelStatusBar+1;
                    UIViewController *controller=[UIViewController new];GWField *field=[[GWField alloc] initWithFrame:stage.bounds];
                    controller.view=field;stage.rootViewController=controller;__weak UIWindow *weakStage=stage;
                    field.onClose=^{weakStage.hidden=YES;[stages removeObjectForKey:weakHome];[fields removeObjectForKey:weakHome];weakButton.hidden=NO;NSLog(@"GravityWell closed");};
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
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){for (GWField *f in fields.objectEnumerator.allObjects) [f leave];}];
        Refresh();NSLog(@"GravityWell loaded");
    });
}
