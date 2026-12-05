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

PKG_BUILD_DEPENDS:=protobuf-c/host

CONFIGURE_OPTS := \
	--sysconfdir=/etc/kismet \
	--bindir=/usr/bin \
	--disable-python-tools \
	--with-protoc=$(STAGING_DIR_HOSTPKG)/bin/protoc \
	--enable-protobuflite \
	--disable-element-typesafety \
	--disable-debuglibs \
	--disable-libcap \
	--enable-libwebsockets \
	--disable-libnm \
	--disable-wifi-coconut \
	--disable-librtlsdr \
	--disable-mosquitto \
	--disable-ubertooth \
	--disable-lmsensors
