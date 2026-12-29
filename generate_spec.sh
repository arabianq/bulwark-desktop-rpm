#!/bin/bash
set -euo pipefail

REPO="bulwarkmail/desktop"
API_URL="https://api.github.com/repos/${REPO}/releases?per_page=10"

AUTH_HEADER=()
if [ -n "${GITHUB_TOKEN:-}" ]; then
    AUTH_HEADER=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
fi

RELEASES_JSON="$(curl -fsSL "${AUTH_HEADER[@]}" "$API_URL")"

# Pick the newest non-draft release that contains both x86_64 and aarch64 RPM assets.
RELEASE_DATA="$(echo "$RELEASES_JSON" | jq -r '
  [ .[]
    | select(.draft == false)
    | . as $rel
    | ($rel.assets | map(select(.name | endswith(".x86_64.rpm"))) | first) as $x86
    | ($rel.assets | map(select(.name | endswith(".aarch64.rpm"))) | first) as $arm
    | select($x86 != null and $arm != null)
    | {
        tag: $rel.tag_name,
        x86_url: $x86.browser_download_url,
        arm_url: $arm.browser_download_url
      }
  ] | first
')"

if [ -z "$RELEASE_DATA" ] || [ "$RELEASE_DATA" = "null" ]; then
    echo "error: could not find a release with x86_64 and aarch64 RPM assets" >&2
    exit 1
fi

TAG="$(echo "$RELEASE_DATA" | jq -r '.tag')"
URL_X86_64="$(echo "$RELEASE_DATA" | jq -r '.x86_url')"
URL_AARCH64="$(echo "$RELEASE_DATA" | jq -r '.arm_url')"

# Strip leading 'v' and convert '-' to '~' for RPM pre-release versioning (e.g. 0.1.0-beta.96 -> 0.1.0~beta.96).
VERSION="${TAG#v}"
RPM_VERSION="${VERSION//-/\~}"

cat <<EOF > bulwark.spec
%global debug_package %{nil}
%global _build_id_links none
%global __brp_strip %{nil}
%global __brp_strip_comment_note %{nil}
%global __brp_strip_static_archive %{nil}
%global __brp_check_rpaths %{nil}

Name:           bulwark
Version:        ${RPM_VERSION}
Release:        1%{?dist}
Summary:        Bulwark Mail for the desktop

License:        AGPL-3.0-only
URL:            https://bulwarkmail.org
Source0:        ${URL_X86_64}
Source1:        ${URL_AARCH64}

ExclusiveArch:  x86_64 aarch64
AutoReqProv:    no

BuildRequires:  cpio
BuildRequires:  rpm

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
rpm2cpio %{SOURCE0} | (cd %{buildroot} && cpio -idmu --no-absolute-filenames)
%endif
%ifarch aarch64
rpm2cpio %{SOURCE1} | (cd %{buildroot} && cpio -idmu --no-absolute-filenames)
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
EOF

echo "Generated bulwark.spec for version ${RPM_VERSION} (${TAG})"
