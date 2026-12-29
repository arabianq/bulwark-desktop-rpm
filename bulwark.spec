%global debug_package %{nil}
%global _build_id_links none
%global __brp_strip %{nil}
%global __brp_strip_comment_note %{nil}
%global __brp_strip_static_archive %{nil}
%global __brp_check_rpaths %{nil}

Name:           bulwark
Version:        0.1.0~beta.96
Release:        1%{?dist}
Summary:        Bulwark Mail for the desktop

License:        AGPL-3.0-only
URL:            https://bulwarkmail.org
Source0:        https://github.com/bulwarkmail/desktop/releases/download/v0.1.0-beta.96/bulwark-0.1.0-beta.96.x86_64.rpm
Source1:        https://github.com/bulwarkmail/desktop/releases/download/v0.1.0-beta.96/bulwark-0.1.0-beta.96.aarch64.rpm

ExclusiveArch:  x86_64 aarch64
AutoReqProv:    no

BuildRequires:  rpm
BuildRequires:  tar

Requires:       alsa-lib
Requires:       at-spi2-core
Requires:       gtk3
Requires:       libXScrnSaver
Requires:       libXtst
Requires:       libdrm
Requires:       libnotify
Requires:       libsecret
Requires:       libuuid
Requires:       mesa-libgbm
Requires:       nss
Requires:       xdg-utils

%description
Bulwark Mail for the desktop: a thin Electron shell around the Bulwark JMAP webmail client.

%prep
# Upstream RPM is unpacked directly during installation.

%build
# Pre-compiled Electron application, nothing to build.

%install
mkdir -p %{buildroot}
%ifarch x86_64
rpm2archive %{SOURCE0} | tar -xzf - -C %{buildroot}
%endif
%ifarch aarch64
rpm2archive %{SOURCE1} | tar -xzf - -C %{buildroot}
%endif

chmod 0755 %{buildroot}/opt/Bulwark/chrome-sandbox
rm -rf %{buildroot}/usr/lib/.build-id
rmdir %{buildroot}/usr/lib 2>/dev/null || true

mkdir -p %{buildroot}%{_bindir}
ln -sf /opt/Bulwark/bulwark %{buildroot}%{_bindir}/bulwark

%files
/opt/Bulwark
%{_bindir}/bulwark
%{_datadir}/applications/bulwark.desktop
%{_datadir}/icons/hicolor/*/apps/bulwark.png
%{_datadir}/mime/packages/bulwark.xml
