PKG_UPSTREAM_VERSION:=2026-10-R1
PKG_VERSION:=2026.10.1
PKG_RELEASE:=1

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)
PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/kismetwireless/kismet.git
PKG_SOURCE_VERSION:=kismet-$(PKG_UPSTREAM_VERSION)
PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION)-$(PKG_SOURCE_VERSION).tar.gz
PKG_SOURCE_SUBDIR:=$(PKG_NAME)-$(PKG_VERSION)

PKG_USE_MIPS16:=0
# The packages' own Build/Compile pass $(PKG_JOBS); package.mk clears MAKEFLAGS
PKG_BUILD_PARALLEL:=1

# Capture helpers link libwebsockets (remote capture) and libcap (which it pulls in)
KISMET_CAPTURE_DEPENDS:=+libpthread +libcap \
	+KISMET_LWS_MBEDTLS:libwebsockets-mbedtls \
	+!KISMET_LWS_MBEDTLS:libwebsockets-openssl

ifneq ($(filter kismet-capture-%,$(PKG_NAME)),)
define Package/$(PKG_NAME)/config
  config KISMET_LWS_MBEDTLS
	bool "Use libwebsockets-mbedtls instead of libwebsockets-openssl"
	default n
	help
	  Kismet capture helpers link libwebsockets for remote capture.
	  Shared by every Kismet capture package.
endef
endif

# Options that would otherwise turn on when their libraries happen to be in staging
CONFIGURE_OPTS := \
	--sysconfdir=/etc/kismet \
	--bindir=/usr/bin \
	--disable-python-tools \
	--disable-element-typesafety \
	--disable-debuglibs \
	--disable-libcap \
	--enable-libwebsockets \
	--disable-libnm \
	--disable-wifi-coconut \
	--disable-librtlsdr \
	--disable-mosquitto \
	--disable-ubertooth \
	--disable-lmsensors \
	--disable-usbwifi \
	--disable-mm8108 \
	--disable-usbserial \
	--disable-cell \
	--disable-firmware-compression
