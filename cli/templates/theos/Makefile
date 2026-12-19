TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = __NAME__
__NAME___FILES = Tweak.x
__NAME___CFLAGS = -fobjc-arc
__NAME___FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
