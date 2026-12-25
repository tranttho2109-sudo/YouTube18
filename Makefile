ARCHS = armv7
TARGET = iphone:clang:10.3:6.0
THEOS_PACKAGE_COMPRESS = gzip
_THEOS_PLATFORM_DPKG_DEB_COMPRESSION = gzip

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = YouTube18
YouTube18_FILES = main.m YT18Model.m YT18UIHelpers.m YT18WatchViewController.m YT18AppDelegate.m
YouTube18_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore AVFoundation CoreMedia MediaPlayer AudioToolbox
YouTube18_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-variable
YouTube18_INSTALL_PATH = /Applications

include $(THEOS_MAKE_PATH)/application.mk
