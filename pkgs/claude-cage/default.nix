# Claude Cage —— 上游只发布 Ubuntu/Debian 的 .deb 安装包，这里直接打包发布产物。
#
# 为什么不做 autoPatchelf：
#   cage-desktop 是动态链接的可执行文件，链接了 Ubuntu 22.04 的 GTK3、
#   WebKitGTK 4.1 和 ICU 74。nixpkgs 里的 ICU 是 76.x，soname 不兼容
#   （需要 libicudata.so.74），强行 patchelf 会解析失败。
#   因此这里保留它原有的系统动态链接器，运行时使用宿主机的 GTK/WebKit，
#   即 deb 的 Depends 里列出的那些库。
#
#   cage（后端）和 mihomo（代理核心）是静态链接的 Go 二进制，不依赖系统库。
#
# 适用平台：x86_64 Linux，需要系统提供 GTK3 + WebKitGTK 4.1。
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "claude-cage";
  version = "0.1.8";

  src = fetchurl {
    url = "https://github.com/Lee-xeo/Claude-Cage/releases/download/v${finalAttrs.version}/Cage-${finalAttrs.version}-linux-amd64.deb";
    hash = "sha256-fraLAN2Uwmw7KzQIwz0eBH6voIoQu2yoyFEYiWNF4Bg=";
  };

  nativeBuildInputs = [ dpkg ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib $out/bin $out/share/applications $out/share/icons

    # 后端按可执行文件所在目录查找 mihomo 和云端镜像包，
    # 所以整个目录必须原样保留，不能把二进制拆出去。
    cp -a usr/lib/claude-cage $out/lib/claude-cage

    ln -s ../lib/claude-cage/cage $out/bin/claude-cage
    ln -s ../lib/claude-cage/cage-desktop $out/bin/cage-desktop

    install -Dm644 usr/share/applications/io.github.lee_xeo.Cage.desktop \
      $out/share/applications/io.github.lee_xeo.Cage.desktop
    install -Dm644 usr/share/icons/hicolor/512x512/apps/io.github.lee_xeo.Cage.png \
      $out/share/icons/hicolor/512x512/apps/io.github.lee_xeo.Cage.png

    # deb 里写死了 /usr/bin 路径，改成走 PATH
    substituteInPlace $out/share/applications/io.github.lee_xeo.Cage.desktop \
      --replace-fail 'Exec=/usr/bin/cage-desktop' 'Exec=cage-desktop'

    runHook postInstall
  '';

  meta = {
    description = "Isolated coding workspace with a persistent Linux VM";
    longDescription = ''
      Cage combines projects, terminals, a browser and an editor in a native
      desktop window. Select a local virtual machine or connect to a Cage
      server over SSH.

      This package repackages the upstream .deb release. The desktop UI uses
      the host system's GTK3 and WebKitGTK 4.1 (see the deb's Depends).
    '';
    homepage = "https://github.com/Lee-xeo/Claude-Cage";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "claude-cage";
  };
})
