{ pkgs, ... }:

{
  # Baseline libraries for unpatched Linux binaries; defaults already cover
  # bzip2, curl, libxml2, openssl, stdenv.cc.cc, xz, and zlib.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      alsa-lib
      at-spi2-core
      cairo
      dbus
      expat
      fontconfig
      freetype
      fuse3
      gdk-pixbuf
      glib
      gtk3
      icu
      libGL
      libX11
      libXcomposite
      libXcursor
      libXdamage
      libXext
      libXfixes
      libXi
      libXrandr
      libXrender
      libayatana-appindicator
      libdrm
      libpulseaudio
      libusb1
      libxcb
      libxkbcommon
      mesa
      nspr
      nss
      pango
      udev
      vulkan-loader
      wayland
    ];
  };
}
