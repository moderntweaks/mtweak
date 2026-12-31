// SPDX-License-Identifier: MIT
#import <UIKit/UIKit.h>
#import <notify.h>
#import "Configuration.h"
static int configurationToken;
static NSArray *Modes(void) {return @[@"Planet",@"Möbius",@"Wave",@"Fold"];}
static NSArray *Details(void) {return @[@"Spin your icons into a globe.",@"Turn a ribbon with a half twist.",@"Press and drag a wave through the grid.",@"Drag sideways to open and fold."];}
static void Publish(void) {
    NSUserDefaults *p=NSUserDefaults.standardUserDefaults;
    uint64_t state=mf_config_pack((unsigned)[p integerForKey:@"mode"],(unsigned)lround([p doubleForKey:@"scale"]*100),(unsigned)lround([p doubleForKey:@"intensity"]*100),[p boolForKey:@"guides"],[p boolForKey:@"rotate"]);
    if (notify_set_state(configurationToken,state)==NOTIFY_STATUS_OK) notify_post(MF_CONFIG_NOTIFICATION);
}
@interface SettingsController : UITableViewController
@end
@implementation SettingsController
- (instancetype)init {return [super initWithStyle:UITableViewStyleInsetGrouped];}
- (void)viewDidLoad {
    [super viewDidLoad];self.title=@"Morph";self.navigationController.navigationBar.prefersLargeTitles=YES;
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {return 3;}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {return s==0?4:2;}
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {return @[@"Home Screen shape",@"Shape controls",@"On your desktop"][s];}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    if (s==0) return Details()[[NSUserDefaults.standardUserDefaults integerForKey:@"mode"]];
    if (s==1) return @"Size affects all shapes. Strength affects Wave and Fold. Settings are saved automatically.";
    return @"Return to the Home Screen and tap ◈ to start. Tap ↺ to restore your icons. Hold the small button for Pause or Settings. Your wallpaper, widgets and Dock background stay on the desktop.";
}
- (CGFloat)tableView:(UITableView *)t heightForRowAtIndexPath:(NSIndexPath *)i {return i.section==1?92:60;}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)i {
    NSUserDefaults *p=NSUserDefaults.standardUserDefaults;
    UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];cell.selectionStyle=UITableViewCellSelectionStyleNone;
    if (i.section==0) {
        cell.textLabel.text=Modes()[i.row];cell.detailTextLabel.text=Details()[i.row];cell.detailTextLabel.textColor=UIColor.secondaryLabelColor;
        cell.imageView.image=[UIImage systemImageNamed:@[@"globe",@"infinity",@"waveform.path",@"square.stack.3d.up"][i.row]];
        cell.accessoryType=[p integerForKey:@"mode"]==i.row?UITableViewCellAccessoryCheckmark:UITableViewCellAccessoryNone;
        cell.accessibilityIdentifier=[@"mode-" stringByAppendingString:Modes()[i.row]];return cell;
    }
    if (i.section==2) {
        NSString *key=i.row?@"rotate":@"guides";cell.textLabel.text=i.row?@"Slow rotation":@"Surface guides";
        UISwitch *toggle=[UISwitch new];toggle.on=[p boolForKey:key];toggle.tag=i.row;
        toggle.accessibilityLabel=cell.textLabel.text;[toggle addTarget:self action:@selector(toggle:) forControlEvents:UIControlEventValueChanged];cell.accessoryView=toggle;return cell;
    }
    NSString *key=i.row?@"intensity":@"scale";
    UILabel *label=[UILabel new];label.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];label.text=i.row?@"Strength":@"Size";
    UISlider *slider=[UISlider new];slider.minimumValue=i.row?.25:.72;slider.maximumValue=i.row?1.2:1.15;slider.value=[p doubleForKey:key];slider.tag=i.row;
    slider.accessibilityLabel=label.text;
    [slider addTarget:self action:@selector(slide:) forControlEvents:UIControlEventValueChanged];
    UIStackView *stack=[[UIStackView alloc] initWithArrangedSubviews:@[label,slider]];stack.axis=UILayoutConstraintAxisVertical;stack.spacing=8;stack.translatesAutoresizingMaskIntoConstraints=NO;
    [cell.contentView addSubview:stack];[NSLayoutConstraint activateConstraints:@[[stack.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:20],[stack.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-20],[stack.centerYAnchor constraintEqualToAnchor:cell.contentView.centerYAnchor]]];return cell;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)i {
    if (i.section) return;[NSUserDefaults.standardUserDefaults setInteger:i.row forKey:@"mode"];Publish();[t reloadData];
}
- (void)slide:(UISlider *)slider {[NSUserDefaults.standardUserDefaults setDouble:slider.value forKey:slider.tag?@"intensity":@"scale"];Publish();}
- (void)toggle:(UISwitch *)toggle {[NSUserDefaults.standardUserDefaults setBool:toggle.on forKey:toggle.tag?@"rotate":@"guides"];Publish();}
@end
@interface SettingsScene : UIResponder <UIWindowSceneDelegate>
@property (nonatomic,strong) UIWindow *window;
@end
@implementation SettingsScene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    self.window=[[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];self.window.rootViewController=[[UINavigationController alloc] initWithRootViewController:[SettingsController new]];[self.window makeKeyAndVisible];Publish();
}
- (void)sceneDidBecomeActive:(UIScene *)scene {Publish();}
@end
@interface SettingsApp : UIResponder <UIApplicationDelegate>
@end
@implementation SettingsApp
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    [NSUserDefaults.standardUserDefaults registerDefaults:@{@"mode":@0,@"scale":@1,@"intensity":@.9,@"guides":@NO,@"rotate":@YES}];
    notify_register_check(MF_CONFIG_NOTIFICATION,&configurationToken);return YES;
}
- (UISceneConfiguration *)application:(UIApplication *)app configurationForConnectingSceneSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    UISceneConfiguration *c=[[UISceneConfiguration alloc] initWithName:@"Morph Settings" sessionRole:session.role];c.delegateClass=SettingsScene.class;return c;
}
@end
int main(int argc,char **argv) {@autoreleasepool {return UIApplicationMain(argc,argv,nil,NSStringFromClass(SettingsApp.class));}}
