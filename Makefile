TARGET := iphone:clang:latest:14.0
ARCHS := arm64 arm64e
INSTALL_TARGET_PROCESSES := SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := BrhoTweak

BrhoTweak_FILES := Tweak.xm UserAuthManager.m BrhoBannerView.m AuthViewV2.m
BrhoTweak_CFLAGS := -fobjc-arc -Wno-deprecated-declarations
BrhoTweak_FRAMEWORKS := UIKit Foundation QuartzCore Security

include $(THEOS_MAKE_PATH)/tweak.mk
