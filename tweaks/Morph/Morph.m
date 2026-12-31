// SPDX-License-Identifier: MIT
// Actual SBIconView backing layers projected from parametric 3D surfaces.
// View ownership stays with SpringBoard; layer ownership is restored on exit.
// SpringBoard class names observed at runtime in Carryseed; no private headers.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "MorphGeometry.h"
#import "Configuration.h"
#import <notify.h>

static UIColor *Mint(CGFloat a) {return [UIColor colorWithRed:.42 green:.94 blue:.82 alpha:a];}
static NSArray<NSString *> *Names(void) {return @[@"Planet",@"Möbius",@"Wave",@"Fold"];}
static CGRect StageRect(UIView *view,UIView *stage) {
    if (view.window==stage.window) return [view convertRect:view.bounds toView:stage];
    CGRect r=[view convertRect:view.bounds toView:view.window];
    r=[view.window convertRect:r toWindow:stage.window];return [stage convertRect:r fromView:stage.window];
}
static void Find(UIView *v,NSMutableArray *out) {
    if (v.hidden || v.alpha<.2) return;
    if ([NSStringFromClass(v.class) isEqualToString:@"SBIconView"]) {[out addObject:v];return;}
    for (UIView *s in v.subviews) Find(s,out);
}
static void Labels(UIView *v,NSMapTable *saved) {
    NSString *name=NSStringFromClass(v.class);
    if ([name containsString:@"IconImage"]) return;
    if ([name containsString:@"Label"]) {[saved setObject:@(v.alpha) forKey:v];v.alpha=0;return;}
    for (UIView *s in v.subviews) Labels(s,saved);
}
static CGRect ImageRect(UIView *v,UIView *icon) {
    if ([NSStringFromClass(v.class) containsString:@"IconImage"]) return [v convertRect:v.bounds toView:icon];
    for (UIView *s in v.subviews) {CGRect r=ImageRect(s,icon);if (!CGRectIsEmpty(r)) return r;}
    return CGRectZero;
}
@interface MFIcon : NSObject
@property UIView *view,*parent;
@property NSUInteger index;
@property CGPoint center,anchor;
@property CGRect bounds;
@property CATransform3D transform;
@property CGFloat z,alpha;
@property float opacity;
@property BOOL doubleSided,interactive;
@property MFV home;
@property MFFrame from,current;
@property CALayer *mask;
@property CALayer *layerParent;
@property NSUInteger layerIndex;
@property CGFloat gridU,gridV;
@property BOOL dock;
@end
@implementation MFIcon
@end
@interface MFSpace : UIView
@end
@implementation MFSpace
@end

@interface MFPlay : UIView <UIGestureRecognizerDelegate>
@property (weak) UIWindow *home;
@property NSMutableArray<MFIcon *> *icons;
@property MFSpace *space;
@property UIView *shade;
@property UIButton *operation;
@property CGRect sculptureBounds;
@property BOOL guides,rotate;
@property CADisplayLink *clock;
@property NSUserDefaults *prefs;
@property NSMapTable<UIView *,NSNumber *> *parents,*labels;
@property NSMapTable<UIGestureRecognizer *,NSNumber *> *homeGestures;
@property CAShapeLayer *wire;
@property CGSize prepared;
@property CGPoint origin;
@property CGFloat radius,yaw,pitch,zoom,amount,panYaw,panPitch,panAmount,velocity,transition;
@property CGFloat fit;
@property CFTimeInterval last,elapsed;
@property MFV touch;
@property NSInteger mode;
@property BOOL held,paused,closing,ready,returning;
@property UIWindowLevel homeLevel;
@property (copy) void (^onClose)(void);
@end
@implementation MFPlay
- (UIButton *)button:(NSString *)text selector:(SEL)sel {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];[b setTitle:text forState:UIControlStateNormal];
    [b setTitleColor:Mint(1) forState:UIControlStateNormal];b.titleLabel.font=[UIFont systemFontOfSize:23 weight:UIFontWeightMedium];b.backgroundColor=[UIColor.secondarySystemBackgroundColor colorWithAlphaComponent:.9];b.layer.cornerRadius=18;[b setTitleColor:UIColor.labelColor forState:UIControlStateNormal];
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];[self addSubview:b];return b;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.opaque=NO;self.backgroundColor=UIColor.clearColor;self.multipleTouchEnabled=YES;
        _prefs=[[NSUserDefaults alloc] initWithSuiteName:@"dev.mtweak.morph"];
        _parents=[NSMapTable strongToStrongObjectsMapTable];_labels=[NSMapTable strongToStrongObjectsMapTable];
        _homeGestures=[NSMapTable strongToStrongObjectsMapTable];
        _mode=(NSInteger)mf_clamp([_prefs integerForKey:@"mode"],0,3);_zoom=1;_amount=.9;_fit=1;
        _shade=[UIView new];_shade.backgroundColor=UIColor.clearColor;_shade.userInteractionEnabled=NO;[self addSubview:_shade];
        _wire=[CAShapeLayer layer];_wire.fillColor=UIColor.clearColor.CGColor;_wire.strokeColor=Mint(.24).CGColor;_wire.lineWidth=.7;[_shade.layer addSublayer:_wire];
        _space=[MFSpace new];_space.userInteractionEnabled=NO;[self addSubview:_space];
        _operation=[self button:@"↺" selector:@selector(leave)];
        _operation.accessibilityLabel=@"Restore icons";
        _operation.accessibilityHint=@"Hold for Pause or Settings";
        [self updateMenu];
        UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(pan:)];pan.maximumNumberOfTouches=1;pan.delegate=self;[self addGestureRecognizer:pan];
        UIPinchGestureRecognizer *pinch=[[UIPinchGestureRecognizer alloc] initWithTarget:self action:@selector(pinch:)];pinch.delegate=self;[self addGestureRecognizer:pinch];
        UILongPressGestureRecognizer *hold=[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(hold:)];hold.minimumPressDuration=.04;hold.allowableMovement=CGFLOAT_MAX;hold.delegate=self;[self addGestureRecognizer:hold];
        _clock=[CADisplayLink displayLinkWithTarget:self selector:@selector(step:)];_clock.preferredFramesPerSecond=30;[_clock addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];_clock.paused=YES;
    } return self;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)touch {
    if ([g isKindOfClass:UILongPressGestureRecognizer.class] && _mode!=2) return NO;
    for (UIView *v=touch.view;v && v!=self;v=v.superview) if ([v isKindOfClass:UIControl.class]) return NO;
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)a shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)b {
    return _mode==2 && ([a isKindOfClass:UILongPressGestureRecognizer.class] || [b isKindOfClass:UILongPressGestureRecognizer.class]);
}
- (void)updateMenu {
    __weak MFPlay *weak=self;
    UIAction *pause=[UIAction actionWithTitle:_paused?@"Resume":@"Pause" image:[UIImage systemImageNamed:_paused?@"play.fill":@"pause.fill"] identifier:nil handler:^(__kindof UIAction *action){[weak togglePause];}];
    UIAction *settings=[UIAction actionWithTitle:@"Morph Settings" image:[UIImage systemImageNamed:@"gearshape"] identifier:nil handler:^(__kindof UIAction *action){
        [weak restoreNow];[UIApplication.sharedApplication openURL:[NSURL URLWithString:@"morph://settings"] options:@{} completionHandler:nil];
    }];
    _operation.menu=[UIMenu menuWithChildren:@[pause,settings]];
}
- (void)applyConfiguration {
    if (!_ready || _closing || _returning) return;
    for (MFIcon *i in _icons) i.from=i.current;
    _mode=(NSInteger)mf_clamp([_prefs integerForKey:@"mode"],0,3);
    _zoom=[_prefs objectForKey:@"scale"]?mf_clamp([_prefs doubleForKey:@"scale"],.72,1.15):1;
    _amount=[_prefs objectForKey:@"intensity"]?mf_clamp([_prefs doubleForKey:@"intensity"],.25,1.2):.9;
    _guides=[_prefs boolForKey:@"guides"];_rotate=[_prefs objectForKey:@"rotate"]?[_prefs boolForKey:@"rotate"]:YES;
    _yaw=_mode==1?-.32:_mode==3?-.12:.15;_pitch=_mode==0?-.18:_mode==1?.38:_mode==2?.28:-.06;
    _velocity=0;_held=NO;_touch.z=0;_transition=0;_last=0;_clock.paused=NO;
    self.accessibilityValue=[NSString stringWithFormat:@"%@, %lu real icons",Names()[_mode],(unsigned long)_icons.count];
    NSLog(@"Morph mode %@ realIcons %lu",Names()[_mode],(unsigned long)_icons.count);
}
- (CGFloat)shapeRadius {return _radius*(_mode>=2?.85:_mode==1?.90:1);}
- (CGFloat)shapeAspect {return _mode>=2?mf_clamp(_sculptureBounds.size.width/(_sculptureBounds.size.height*.72),1,1.6):1;}
- (void)togglePause {
    _paused=!_paused;_last=0;_clock.paused=_paused && _transition>=1;[self updateMenu];NSLog(@"Morph %@",_paused?@"paused":@"playing");
}
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    return CGRectContainsPoint(_operation.frame,point) || CGRectContainsPoint(_sculptureBounds,point);
}
- (void)layoutSubviews {
    [super layoutSubviews];CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    _shade.frame=self.bounds;_space.frame=self.bounds;_wire.frame=self.bounds;
    _operation.frame=CGRectMake(w-54,h-49,36,36);
    if (_ready) {if (!CGSizeEqualToSize(_prepared,self.bounds.size)) [self restoreNow];return;}
    if (!_home || w<100 || h<200) return;
    _prepared=self.bounds.size;
    NSMutableArray<UIView *> *found=[NSMutableArray array],*visible=[NSMutableArray array];
    for (UIWindow *win in _home.windowScene.windows) {
        NSString *kind=NSStringFromClass(win.class);
        if (!win.hidden && ([kind isEqualToString:@"SBHomeScreenWindow"] || [kind isEqualToString:@"SBFloatingDockWindow"])) Find(win,found);
    }
    for (UIView *v in found) {
        CGRect r=StageRect(v,self);BOOL shown=YES;
        for (UIView *a=v;a;a=a.superview) if (a.hidden || a.alpha<.2) {shown=NO;break;}
        if (shown && r.size.width>25 && r.size.width<140 && r.size.height<160 && CGRectContainsPoint(CGRectInset(self.bounds,10,58),CGPointMake(CGRectGetMidX(r),CGRectGetMidY(r)))) [visible addObject:v];
    }
    [visible sortUsingComparator:^NSComparisonResult(UIView *a,UIView *b){
        CGRect ar=StageRect(a,self),br=StageRect(b,self);CGPoint x=CGPointMake(CGRectGetMidX(ar),CGRectGetMidY(ar)),y=CGPointMake(CGRectGetMidX(br),CGRectGetMidY(br));
        CGFloat d=fabs(x.y-y.y)>20?x.y-y.y:x.x-y.x;return d<0?NSOrderedAscending:d>0?NSOrderedDescending:NSOrderedSame;
    }];
    // Sculpt inside the existing app grid. Widgets, wallpaper and Dock chrome stay put.
    CGRect region=CGRectNull;
    for (UIView *v in visible) {
        BOOL dock=NO;for (UIView *a=v.superview;a;a=a.superview) if ([NSStringFromClass(a.class) containsString:@"Dock"]) {dock=YES;break;}
        if (!dock) region=CGRectUnion(region,StageRect(v,self));
    }
    if (CGRectIsNull(region)) region=CGRectInset(self.bounds,24,100);
    _sculptureBounds=CGRectIntersection(CGRectInset(region,-10,-8),CGRectInset(self.bounds,14,54));
    _origin=CGPointMake(CGRectGetMidX(_sculptureBounds),CGRectGetMidY(_sculptureBounds));
    _radius=MIN(_sculptureBounds.size.width*.38,_sculptureBounds.size.height*.34);
    _icons=[NSMutableArray array];
    for (UIView *v in visible) {
        MFIcon *i=[MFIcon new];i.view=v;i.parent=v.superview;i.index=[v.superview.subviews indexOfObjectIdenticalTo:v];i.center=v.center;i.bounds=v.bounds;
        for (UIView *a=v.superview;a;a=a.superview) if ([NSStringFromClass(a.class) containsString:@"Dock"]) {i.dock=YES;break;}
        i.transform=v.layer.transform;i.anchor=v.layer.anchorPoint;i.z=v.layer.zPosition;i.opacity=v.layer.opacity;i.alpha=v.alpha;i.doubleSided=v.layer.doubleSided;i.interactive=v.userInteractionEnabled;i.mask=v.layer.mask;i.layerParent=v.layer.superlayer;i.layerIndex=[v.layer.superlayer.sublayers indexOfObjectIdenticalTo:v.layer];
        CGRect r=StageRect(v,self);CGPoint p=CGPointMake(CGRectGetMidX(r),CGRectGetMidY(r));
        i.home=mf_v(p.x-_origin.x,p.y-_origin.y,0);i.from=i.current=(MFFrame){i.home,mf_v(1,0,0),mf_v(0,1,0)};[_icons addObject:i];
    }
    if (_icons.count<6) {NSLog(@"Morph needs six visible app icons");dispatch_async(dispatch_get_main_queue(),^{[self restoreNow];});return;}
    NSUInteger appCount=0;for (MFIcon *i in _icons) if (!i.dock) appCount++;
    NSUInteger appRows=(appCount+3)/4,rows=MAX(2,appRows+(_icons.count-appCount+3)/4),appIndex=0,dockIndex=0;
    for (MFIcon *i in _icons) {
        NSUInteger n=i.dock?dockIndex++:appIndex++,row=n/4+(i.dock?appRows:0);
        i.gridU=-.75+(n%4)*.5;i.gridV=-1+(row+.5)*2/rows;
    }
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for (MFIcon *i in _icons) {
        if (![_parents objectForKey:i.parent]) [_parents setObject:@(i.parent.hidden) forKey:i.parent];
        [_space.layer addSublayer:i.view.layer];i.view.layer.transform=CATransform3DIdentity;i.view.layer.anchorPoint=CGPointMake(.5,.5);i.view.layer.position=CGPointMake(_origin.x+i.home.x,_origin.y+i.home.y);i.view.layer.doubleSided=YES;
        for (UIView *s in i.view.subviews) Labels(s,_labels);
        CGRect image=ImageRect(i.view,i.view);if (CGRectIsEmpty(image)) image=CGRectMake(i.bounds.origin.x,i.bounds.origin.y,i.bounds.size.width,MIN(i.bounds.size.width,i.bounds.size.height));
        CAShapeLayer *mask=[CAShapeLayer layer];mask.frame=i.view.bounds;mask.path=[UIBezierPath bezierPathWithRect:image].CGPath;i.view.layer.mask=mask;
    }
    [CATransaction commit];
    // The stage lives inside Home Screen's root. Its ancestor gestures must not
    // interpret a Wave hold as a request to edit the underlying Home Screen.
    for (UIView *v=self.superview;v;v=v.superview) for (UIGestureRecognizer *g in v.gestureRecognizers) {
        [_homeGestures setObject:@(g.enabled) forKey:g];g.enabled=NO;
    }
    NSLog(@"Morph suspended %lu Home Screen gestures",(unsigned long)_homeGestures.count);
    _ready=YES;[self applyConfiguration];
    NSLog(@"Morph ready %lu actual SBIconViews %.0fx%.0f",(unsigned long)_icons.count,w,h);
}
- (MFFrame)target:(MFIcon *)icon index:(NSUInteger)n {
    NSUInteger count=_icons.count;double u=0,v=0;
    if (_mode==0) {u=fmod(n*.618033988749895,1);v=acos(1-2*(n+.5)/count)/M_PI;}
    else if (_mode==1) {NSUInteger rows=(count+1)/2;u=(double)(n/2)/rows+_elapsed*.012;v=n%2?.8:-.8;}
    else {u=icon.gridU;v=icon.gridV;}
    MFFrame f=mf_frame((int)_mode,u,v,_elapsed,_amount,_touch);CGFloat aspect=[self shapeAspect];
    if (_mode>=2) f=mf_frame_stretch(f,aspect,_mode==3?aspect:1);
    f=mf_frame_rotate(f,_yaw,_pitch);
    CGFloat radius=[self shapeRadius];double desired=_mode==0?radius*sqrt(4*M_PI/count)*.64:_mode==1?radius*.43:radius*.36*sqrt(aspect);
    double scale=mf_clamp(desired/icon.bounds.size.width,.35,1.15)*_zoom;
    f.p=mf_scale(f.p,radius*_zoom);f.u=mf_scale(f.u,scale);f.v=mf_scale(f.v,scale);return f;
}
- (void)render {
    if (!_ready || _closing) return;
    CGFloat t=mf_ease(_transition),camera=MAX(500,_radius*5);
    NSUInteger n=0;CGFloat fit=1,top=CGRectGetMinY(_sculptureBounds),bottom=CGRectGetMaxY(_sculptureBounds);
    for (MFIcon *i in _icons) {
        MFFrame goal=_returning?(MFFrame){i.home,mf_v(1,0,0),mf_v(0,1,0)}:[self target:i index:n++];
        i.current=mf_frame_mix(i.from,goal,t);
        if (!_returning) for (int x=-1;x<=1;x+=2) for (int y=-1;y<=1;y+=2) {
            MFFrame f=i.current;MFV p=mf_add(f.p,mf_add(mf_scale(f.u,x*i.bounds.size.width*.5),mf_scale(f.v,y*i.bounds.size.height*.5)));
            CGFloat k=1/(1-p.z/camera),px=p.x*k,py=p.y*k;
            if (px<0) fit=MIN(fit,(_origin.x-CGRectGetMinX(_sculptureBounds))/-px);else if (px>0) fit=MIN(fit,(CGRectGetMaxX(_sculptureBounds)-_origin.x)/px);
            if (py<0) fit=MIN(fit,(_origin.y-top)/-py);else if (py>0) fit=MIN(fit,(bottom-_origin.y)/py);
        }
    }
    _fit=_returning?1:1-(1-mf_clamp(fit,.1,1))*t;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for (UIView *label in _labels.keyEnumerator) label.alpha=0;
    // Project each real tile independently, then paint back to front. This keeps
    // masks and UI siblings out of a shared 3D depth pass (important in Carryseed).
    for (MFIcon *i in _icons) {
        MFFrame f=i.current;f.p.x*=_fit;f.p.y*=_fit;f.u.x*=_fit;f.u.y*=_fit;f.v.x*=_fit;f.v.y*=_fit;i.current=f;
        CATransform3D m=CATransform3DIdentity;
        // Perspective at each tile's center, with affine tangent foreshortening.
        // A projective m44/m14 transform is unstable during animated Core Animation
        // composition in Carryseed. Keep each tile affine; depth still sets its
        // position, size, lighting and draw order.
        CGFloat perspective=1/(1-f.p.z/camera);
        m.m11=f.u.x*perspective;m.m12=f.u.y*perspective;
        m.m21=f.v.x*perspective;m.m22=f.v.y*perspective;
        MFV normal=mf_unit(mf_cross(f.u,f.v));
        i.view.layer.transform=m;i.view.layer.position=CGPointMake(_origin.x+f.p.x*perspective,_origin.y+f.p.y*perspective);i.view.layer.zPosition=0;
        CGFloat light=(_mode==0?mf_clamp(.5+.5*f.p.z/(_radius*_zoom),.24,1):mf_clamp(.7+.3*fabs(normal.z),.4,1));
        i.view.layer.opacity=i.opacity*(_returning?1:((1-t)+t*light));
    }
    NSArray<MFIcon *> *depth=[_icons sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(MFIcon *a,MFIcon *b){double d=a.current.p.z-b.current.p.z;return d<0?NSOrderedAscending:d>0?NSOrderedDescending:NSOrderedSame;}];
    for (MFIcon *i in depth) [_space.layer addSublayer:i.view.layer];
    if (_returning) {_shade.alpha=1-t;_wire.opacity=_guides?1-t:0;}
    else {
        UIBezierPath *path=[UIBezierPath bezierPath];
        NSInteger lines=_mode==0?10:_mode==1?3:11;
        for (NSInteger line=0;line<lines;line++) {
            BOOL move=YES;
            for (NSInteger j=0;j<=64;j++) {
                double u,v,a=(double)j/64;
                if (_mode==0) {u=line<6?line/6.0:a;v=line<6?a:(line-5)/5.0;}
                else if (_mode==1) {u=a;v=line-1;}
                else {u=line<5?-1+line*.5:-1+2*a;v=line<5?-1+2*a:-1+(line-5)*.4;}
                MFV p=mf_surface((int)_mode,u,v,_elapsed,_amount,_touch);if (_mode>=2) {p.x*=[self shapeAspect];if (_mode==3) p.z*=[self shapeAspect];}p=mf_scale(mf_rotate(p,_yaw,_pitch),[self shapeRadius]*_zoom);
                CGFloat k=_fit/(1-p.z/camera);CGPoint point=CGPointMake(_origin.x+p.x*k,_origin.y+p.y*k);
                if (_mode==0 && p.z<-_radius*.14) {move=YES;continue;}
                if (move) {[path moveToPoint:point];move=NO;} else [path addLineToPoint:point];
            }
        }
        _wire.path=path.CGPath;_wire.opacity=_guides?t:0;
    }
    [CATransaction commit];[self setNeedsDisplay];
}
- (void)step:(CADisplayLink *)link {
    if (_closing) return;if (!_last) {_last=link.timestamp;return;}
    CGFloat dt=MIN(.05,link.timestamp-_last);_last=link.timestamp;
    _transition=MIN(1,_transition+dt/(_returning?.65:1.05));
    CGFloat pressure=_held && _mode==2?1:0;_touch.z+=(pressure-_touch.z)*MIN(1,dt*9);
    if (!_paused && !_returning) {_elapsed+=dt;if (_rotate && !_held && (_mode==0 || _mode==1)) {_yaw+=dt*(.10+_velocity);_velocity*=exp(-3*dt);}}
    [self render];if (_returning && _transition>=1) {[self restoreNow];return;}
    if (_paused && !_held && _transition>=1 && _touch.z<.001) _clock.paused=YES;
}
- (void)pan:(UIPanGestureRecognizer *)g {
    if (!_ready || _closing || _returning) return;CGPoint d=[g translationInView:self],p=[g locationInView:self];
    if (g.state==UIGestureRecognizerStateBegan) {_held=YES;_panYaw=_yaw;_panPitch=_pitch;_panAmount=_amount;_clock.paused=NO;_last=0;}
    if (_mode==2) {CGFloat r=[self shapeRadius]*_zoom*MAX(.1,_fit);_touch=mf_v((p.x-_origin.x)/(r*1.12*[self shapeAspect]),(p.y-_origin.y)/(r*1.42),_touch.z);}
    else if (_mode==3) {_amount=mf_clamp(_panAmount-d.x/self.bounds.size.width,.25,1.2);_pitch=mf_clamp(_panPitch+d.y/self.bounds.size.height*3.8,-.8,.8);}
    else {_yaw=_panYaw+d.x/self.bounds.size.width*4.8;_pitch=mf_clamp(_panPitch-d.y/self.bounds.size.height*3.8,-1.1,1.1);}
    if (g.state==UIGestureRecognizerStateEnded || g.state==UIGestureRecognizerStateCancelled) {_held=NO;_velocity=mf_clamp([g velocityInView:self].x/self.bounds.size.width*3,-1.5,1.5);NSLog(@"Morph gesture %@",Names()[_mode]);}
    [self render];
}
- (void)hold:(UILongPressGestureRecognizer *)g {
    if (!_ready || _mode!=2 || _closing || _returning) return;
    CGPoint p=[g locationInView:self];CGFloat r=[self shapeRadius]*_zoom*MAX(.1,_fit);_touch.x=(p.x-_origin.x)/(r*1.12*[self shapeAspect]);_touch.y=(p.y-_origin.y)/(r*1.42);
    _held=g.state==UIGestureRecognizerStateBegan || g.state==UIGestureRecognizerStateChanged;_clock.paused=NO;_last=0;
}
- (void)pinch:(UIPinchGestureRecognizer *)g {
    if (!_ready || _closing || _returning) return;
    _zoom=mf_clamp(_zoom*g.scale,.72,1.15);g.scale=1;if (_mode<2) {_amount=.25+(_zoom-.72)/.43*.95;}_clock.paused=NO;_last=0;[self render];
    if (g.state==UIGestureRecognizerStateEnded) NSLog(@"Morph pinch zoom %.3f",_zoom);
}
- (void)leave {
    if (_closing || _returning) return;
    if (!_ready) {[self restoreNow];return;}
    for (MFIcon *i in _icons) i.from=i.current;
    _returning=YES;_held=NO;_transition=0;_last=0;_clock.paused=NO;
    _operation.enabled=NO;
}
- (void)restoreNow {
    if (_closing) return;_closing=YES;[_clock invalidate];_clock=nil;
    NSArray<MFIcon *> *ordered=[_icons sortedArrayUsingComparator:^NSComparisonResult(MFIcon *a,MFIcon *b){return a.layerIndex<b.layerIndex?NSOrderedAscending:a.layerIndex>b.layerIndex?NSOrderedDescending:NSOrderedSame;}];
    [CATransaction begin];[CATransaction setDisableActions:YES];BOOL valid=YES;
    for (MFIcon *i in ordered) {
        [i.layerParent insertSublayer:i.view.layer atIndex:(unsigned)MIN(i.layerIndex,i.layerParent.sublayers.count)];
        i.view.layer.transform=CATransform3DIdentity;i.view.layer.mask=i.mask;i.view.layer.anchorPoint=i.anchor;i.view.bounds=i.bounds;i.view.center=i.center;i.view.layer.transform=i.transform;i.view.layer.zPosition=i.z;i.view.alpha=i.alpha;i.view.layer.opacity=i.opacity;i.view.layer.doubleSided=i.doubleSided;i.view.userInteractionEnabled=i.interactive;
        BOOL ok=i.view.superview==i.parent && i.view.layer.superlayer==i.layerParent && fabs(i.view.center.x-i.center.x)<.001 && fabs(i.view.center.y-i.center.y)<.001 && CATransform3DEqualToTransform(i.view.layer.transform,i.transform) && i.view.layer.mask==i.mask;
        if (!ok) NSLog(@"Morph restore mismatch %@ centre %.4f %.4f expected %.4f %.4f parent %d transform %d",NSStringFromClass(i.parent.class),i.view.center.x,i.view.center.y,i.center.x,i.center.y,i.view.superview==i.parent,CATransform3DEqualToTransform(i.view.layer.transform,i.transform));
        valid=valid && ok;
    }
    for (UIView *v in _labels.keyEnumerator) v.alpha=[[_labels objectForKey:v] doubleValue];
    for (UIView *v in _parents.keyEnumerator) v.hidden=[[_parents objectForKey:v] boolValue];
    [_labels removeAllObjects];[_parents removeAllObjects];
    for (UIGestureRecognizer *g in _homeGestures.keyEnumerator) g.enabled=[[_homeGestures objectForKey:g] boolValue];
    [_homeGestures removeAllObjects];
    _home.windowLevel=_homeLevel;
    [CATransaction commit];NSLog(@"Morph restored %lu verified %@",(unsigned long)_icons.count,valid?@"YES":@"NO");
    [_icons removeAllObjects];[self removeFromSuperview];if (_onClose) _onClose();
}
@end

static NSMapTable<UIWindow *,UIButton *> *buttons;
static NSMapTable<UIWindow *,MFPlay *> *plays;
static void ReadConfiguration(int token) {
    uint64_t state=0;if (notify_get_state(token,&state)!=NOTIFY_STATUS_OK || !mf_config_valid(state)) return;
    NSUserDefaults *p=[[NSUserDefaults alloc] initWithSuiteName:@"dev.mtweak.morph"];
    [p setInteger:state&3 forKey:@"mode"];[p setDouble:((state>>2)&255)/100.0 forKey:@"scale"];
    [p setDouble:((state>>10)&255)/100.0 forKey:@"intensity"];[p setBool:(state>>18)&1 forKey:@"guides"];[p setBool:(state>>19)&1 forKey:@"rotate"];
    for (MFPlay *play in plays.objectEnumerator.allObjects) [play applyConfiguration];
}
static void Refresh(void) {
    for (UIWindow *home in plays.keyEnumerator.allObjects) if (home.hidden || !home.windowScene || [plays objectForKey:home].superview!=(home.rootViewController.view?:home)) [[plays objectForKey:home] restoreNow];
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *home in ((UIWindowScene *)scene).windows) {
            if (home.hidden || ![NSStringFromClass(home.class) isEqualToString:@"SBHomeScreenWindow"]) continue;
            UIView *root=home.rootViewController.view?:home;
            UIButton *b=[buttons objectForKey:home];
            if (!b) {
                b=[UIButton buttonWithType:UIButtonTypeSystem];[b setTitle:@"◈" forState:UIControlStateNormal];[b setTitleColor:Mint(1) forState:UIControlStateNormal];b.titleLabel.font=[UIFont systemFontOfSize:23];b.backgroundColor=[UIColor.secondarySystemBackgroundColor colorWithAlphaComponent:.9];b.layer.cornerRadius=18;[b setTitleColor:UIColor.labelColor forState:UIControlStateNormal];b.accessibilityLabel=@"Start Morph";
                __weak UIWindow *weakHome=home;__weak UIButton *weakButton=b;
                [b addAction:[UIAction actionWithHandler:^(__kindof UIAction *action){
                    UIWindow *h=weakHome;if (!h || [plays objectForKey:h]) return;
                    // Use the actual Home Screen window's coordinate space. A separate
                    // controller window can rotate independently on Duo's inner display.
                    UIView *root=h.rootViewController.view?:h;
                    MFPlay *play=[[MFPlay alloc] initWithFrame:root.bounds];play.home=h;play.homeLevel=h.windowLevel;
                    play.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
                    play.onClose=^{[plays removeObjectForKey:weakHome];weakButton.hidden=NO;};
                    [plays setObject:play forKey:h];weakButton.hidden=YES;[root addSubview:play];
                }] forControlEvents:UIControlEventTouchUpInside];
                b.menu=[UIMenu menuWithChildren:@[[UIAction actionWithTitle:@"Morph Settings" image:[UIImage systemImageNamed:@"gearshape"] identifier:nil handler:^(__kindof UIAction *action){[UIApplication.sharedApplication openURL:[NSURL URLWithString:@"morph://settings"] options:@{} completionHandler:nil];}]]];
                [root addSubview:b];[buttons setObject:b forKey:home];
            }
            if (b.superview!=root) [root addSubview:b];
            CGRect frame=CGRectMake(root.bounds.size.width-54,root.bounds.size.height-49,36,36);
            if (!CGRectEqualToRect(b.frame,frame)) NSLog(@"Morph button %.0f %.0f viewport %.0f %.0f",CGRectGetMidX(frame),CGRectGetMidY(frame),root.bounds.size.width,root.bounds.size.height);
            b.frame=frame;
        }
    }
}
__attribute__((constructor)) static void Start(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        buttons=[NSMapTable weakToStrongObjectsMapTable];plays=[NSMapTable weakToStrongObjectsMapTable];
        [NSTimer scheduledTimerWithTimeInterval:2 repeats:YES block:^(NSTimer *timer){Refresh();}];
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){for (MFPlay *p in plays.objectEnumerator.allObjects) [p restoreNow];}];
        // Notification names observed during app launch, locking and display changes in Carryseed.
        for (NSString *name in @[@"SBFrontmostDisplayChangedNotification",@"SBLockScreenUIWillLockNotification",@"SBHomescreenDisplayChangedNotification"]) {
            [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note){
                dispatch_async(dispatch_get_main_queue(),^{for (MFPlay *p in plays.objectEnumerator.allObjects) [p restoreNow];});
            }];
        }
        int token=0;
        if (notify_register_dispatch(MF_CONFIG_NOTIFICATION,&token,dispatch_get_main_queue(),^(int received){ReadConfiguration(received);})==NOTIFY_STATUS_OK) ReadConfiguration(token);
        Refresh();NSLog(@"Morph loaded");
    });
}
