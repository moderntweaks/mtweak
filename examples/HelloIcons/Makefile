# SPDX-License-Identifier: MIT
# A Theos project: make package THEOS_PACKAGE_SCHEME=rootless FINALPACKAGE=1
TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HelloIcons
HelloIcons_FILES = Tweak.x
HelloIcons_CFLAGS = -fobjc-arc
HelloIcons_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
