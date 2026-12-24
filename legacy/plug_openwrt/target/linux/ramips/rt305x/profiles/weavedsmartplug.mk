#
# Copyright (C) 2012 OpenWrt.org
#
# This is free software, licensed under the GNU General Public License v2.
# See /LICENSE for more information.
#

define Profile/WEAVEDSMARTPLUG
	NAME:=Weaved SmartPlug
	PACKAGES:=
endef

define Profile/WEAVEDSMARTPLUG/Description
	Package set for Weaved SmartPlug
endef

$(eval $(call Profile,WEAVEDSMARTPLUG))
