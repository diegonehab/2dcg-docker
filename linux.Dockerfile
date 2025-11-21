FROM ubuntu:24.04 AS builder

ENV DEBIAN_FRONTEND=noninteractive

# Install basic development tools
# ----------------------------------------------------
RUN \
    apt-get update && \
    apt-get install --no-install-recommends -y \
        build-essential \
        ca-certificates \
        clang-19 \
        curl \
        git \
        gnupg2 \
        libb64-dev \
        libboost-dev \
        libcairo2-dev \
		libdouble-conversion-dev \
        libfreetype6-dev \
		libgsl-dev \
        libgsl-dev \
        libharfbuzz-dev \
        libicu-dev \
        libjpeg-turbo8-dev \
        liblapacke-dev \
        libpng-dev \
        libreadline-dev \
        libwebp-dev \
        mesa-common-dev \
		meson \
        pkg-config \
        python3 \
        subversion \
        unzip \
        vim \
        wget \
        zlib1g-dev \
    && \
    rm -rf /var/lib/apt/lists/*

RUN update-alternatives --install /usr/bin/clang++ clang++ /usr/bin/clang++-19 100 && \
    update-alternatives --install /usr/bin/clang clang /usr/bin/clang-19 100

# So pkg-config finds the base64 library
# ----------------------------------------------------
COPY b64.pc /usr/local/lib/pkgconfig/

# Install Lua 5.3.6 compiled for C++
# ----------------------------------------------------
COPY luapp.patch /root
COPY luapp53.pc /usr/local/lib/pkgconfig/

RUN \
    cd /root && \
    wget https://www.lua.org/ftp/lua-5.3.6.tar.gz && \
    tar -zxvf lua-5.3.6.tar.gz && \
    cd /root/lua-5.3.6 && \
    patch -p1 < ../luapp.patch && \
    make -j$(nproc) CC=g++ MYCFLAGS="-x c++" linux && \
    make install && \
    cd /root && \
    ln -s /usr/local/bin/luapp5.3 /usr/local/bin/luapp && \
    \rm -rf /root/lua-5.3.6

# Install antigrain stroker
# ----------------------------------------------------
COPY agg/agg-stroker.pc /usr/local/lib/pkgconfig/
COPY agg/agg.patch /root

RUN \
    cd /root && \
    svn export -r134 https://svn.code.sf.net/p/agg/svn/agg-web/agg-2.5.tar.gz agg-2.5.tar.gz && \
    tar -zxvf agg-2.5.tar.gz && \
    cd agg-2.5 && \
    patch -p1 < ../agg.patch && \
    make -j$(nproc) && \
    mkdir -p /usr/local/include/strokers/agg2 && \
    mkdir -p /usr/local/lib/pkgconfig && \
    cp -r include/* /usr/local/include/strokers/agg2 && \
    cp src/libagg.a /usr/local/lib/libagg-stroker.a && \
    \rm -rf /root/agg-2.5 && \
    \rm -rf /root/agg-2.5.tar.gz

# Install ghostscript stroker
# ----------------------------------------------------
COPY gs/ghostscript-stroker.pc /usr/local/lib/pkgconfig
COPY gs/ghostscript.patch /root

RUN \
    cd /root && \
    wget https://github.com/ArtifexSoftware/ghostpdl-downloads/releases/download/gs10060/ghostscript-10.06.0.tar.gz && \
    tar -zxvf ghostscript-10.06.0.tar.gz && \
    cd ghostscript-10.06.0 && \
    patch -p1 < ../ghostscript.patch && \
    \rm -rf jpeg && \
    CXXFLAGS="-fPIC" CFLAGS="-fPIC" ./configure --with-drivers=PS --disable-fontconfig --disable-compile-inits --disable-contrib --disable-threading --disable-dbus --disable-cups --disable-gtk --without-libidn --without-libpaper --with-libiconv=no --without-libtiff --without-pdftoraster --without-ijs --without-urf --without-so --without-tesseract --without-x --without-jbig2dec --with-pdf=no --disable-openjpeg && \
	make -j$(nproc) so-only && \
	cd soobj && \
	\rm -f inobtokn.o inouparm.o gsiodevs.o && \
	ar rcu libghostscript-stroker.a *.o && \
	cp libghostscript-stroker.a /usr/local/lib && \
	cd .. && \
	mkdir -p /usr/local/include/strokers/ghostscript/base && \
	cp base/*.h /usr/local/include/strokers/ghostscript/base && \
	cp soobj/arch.h /usr/local/include/strokers/ghostscript && \
    \rm -rf /root/ghostscript-10.06.0 && \
	\rm -rf /root/ghostscript-10.06.0.tar.gz

# Install livarot (Inkscape) stroker
# ----------------------------------------------------
COPY livarot/livarot.patch /root
COPY livarot/makefile.livarot /root
COPY livarot/livarot-stroker.pc /usr/local/lib/pkgconfig

RUN \
    cd /root && \
	wget https://media.inkscape.org/dl/resources/file/inkscape-1.4.2.tar.xz && \
	tar -Jxvf inkscape-1.4.2.tar.xz && \
	patch -p0 < livarot.patch && \
	cd inkscape-1.4.2_2025-05-08_ebf0e940d0 && \
	touch src/config.h && \
	make -j$(nproc) -f ../makefile.livarot && \
	cp liblivarot-stroker.a /usr/local/lib && \
	mkdir -p /usr/local/include/strokers/livarot && \
	mkdir -p /usr/local/include/strokers/livarot/livarot && \
	cp src/livarot/*.h /usr/local/include/strokers/livarot/livarot && \
	mkdir -p /usr/local/include/strokers/livarot/2geom && \
	cp src/3rdparty/2geom/include/2geom/*.h /usr/local/include/strokers/livarot/2geom && \
	touch /usr/local/include/strokers/livarot/config.h && \
    \rm -rf /root/inkscape-0.1.4.2_2025-05-08_ebf0e940d0 && \
    \rm -rf /root/inkscape-1.4.2.tar.xz

# Install mupdf stroker
# ----------------------------------------------------
COPY mupdf/mupdf-stroker.pc /usr/local/lib/pkgconfig
COPY mupdf/mupdf.patch /root

RUN \
    cd /root && \
	wget https://mupdf.com/downloads/archive/mupdf-1.26.8-source.tar.gz && \
	tar -zxvf mupdf-1.26.8-source.tar.gz && \
	patch -p0 < mupdf.patch && \
	cd mupdf-1.26.8-source && \
	HAVE_GLFW=no HAVE_X11=no USE_BROTLI=no USE_HARFBUZZ=no USE_GUMBO=no USE_EXTRACT=no USE_TESSERACT=no USE_LIBARCHIVE=no USE_ZXINGCPP=no XCFLAGS="-fPIC -DNO_ICC" verbose=yes \make libs && \
	cp build/release/libmupdf.a /usr/local/lib/libmupdf-stroker.a && \
	cp build/release/libmupdf-third.a /usr/local/lib && \
	cp -r include/mupdf /usr/local/include/strokers && \
	mkdir -p /usr/local/include/strokers/mupdf/private/fitz && \
	cp source/fitz/*.h /usr/local/include/strokers/mupdf/private/fitz/ && \
    \rm -rf /root/mupdf-1.26.8-source && \
    \rm -rf /root/mupdf-1.26.8-source.tar.gz

# Install cairo stroker
# ----------------------------------------------------
COPY cairo/cairo-stroker.pc /usr/local/lib/pkgconfig
COPY cairo/cairo-traps.patch /root
COPY cairo/cairo-polygon.patch /root

RUN \
	TRIPLET=$(dpkg-architecture -qDEB_HOST_MULTIARCH) && \
    cd /root && \
	wget https://www.cairographics.org/releases/cairo-1.18.4.tar.xz && \
	tar -Jxvf cairo-1.18.4.tar.xz && \
	cd cairo-1.18.4/src && \
	patch < ../../cairo-traps.patch && \
	patch < ../../cairo-polygon.patch && \
	cd .. && \
	wget https://www.cairographics.org/releases/pixman-0.46.4.tar.xz && \
	tar -Jxvf pixman-0.46.4.tar.xz && \
	cd pixman-0.46.4 && \
	meson setup build -Ddefault_library=static -Dgtk=disabled -Dbuildtype=release -Dstrip=true -Ddebug=false -Db_staticpic=true -Ddemos=disabled -Dgnuplot=false -Dgtk=disabled -Dlibpng=disabled -Dopenmp=disabled && \
	ninja -C build && \
	ninja -C build install && \
	mkdir /usr/local/lib/pkgconfig/cairo-stroker-pixman-1 && \
	mv /usr/local/lib/$TRIPLET/pkgconfig/pixman-1.pc  /usr/local/lib/pkgconfig/cairo-stroker-pixman-1 && \
	cd .. && \
 	PKG_CONFIG_PATH=/usr/local/lib/pkgconfig/cairo-stroker-pixman-1:$PKG_CONFIG_PATH meson setup build -Ddefault_library=static -Dbuildtype=release -Db_staticpic=true -Dstrip=true  -Dfontconfig=disabled -Dfreetype=disabled -Dglib=disabled -Dlzo=disabled -Dpng=disabled -Dspectre=disabled -Dtee=disabled -Dtests=disabled -Dxcb=disabled -Dxlib=disabled -Dzlib=disabled && \
 	ninja -C build && \
 	ninja -C build install && \
 	mv /usr/local/lib/$TRIPLET/libcairo.a  /usr/local/lib/$TRIPLET/libcairo-stroker.a && \
 	cp src/cairoint.h /usr/local/include/cairo && \
 	cp src/cairo-ctype-inline.h /usr/local/include/cairo && \
 	cp src/cairo*private.h /usr/local/include/cairo && \
 	cp build/config.h /usr/local/include/cairo && \
 	mv /usr/local/lib/pkgconfig/cairo-stroker-pixman-1/pixman-1.pc /usr/local/lib/$TRIPLET/pkgconfig/cairo-stroker-pixman-1.pc && \
 	rm /usr/local/lib/$TRIPLET/pkgconfig/cairo.pc && \
 	mv /usr/local/include/cairo /usr/local/include/strokers && \
    \rm -rf /root/cairo-1.18.4 && \
    \rm -rf /root/cairo-1.18.4.tar.xz

# Install skia
# ----------------------------------------------------
COPY skia/skia.pc /usr/local/lib/pkgconfig

RUN \
    cd /root && \
	git clone --depth 1 'https://chromium.googlesource.com/chromium/tools/depot_tools.git' && \
	export PATH="${PWD}/depot_tools:${PATH}" && \
	git clone https://skia.googlesource.com/skia.git && \
	cd skia && \
    git checkout bb3b6bd4be0dd757165a5723e1794f7ad2211d49 && \
	python3 tools/git-sync-deps && \
	bin/gn gen out/Static --args='is_official_build=true cc="clang-19" cxx="clang++-19"' && \
	ninja -C out/Static && \
	mkdir /usr/local/include/skia && \
	cp -r include /usr/local/include/skia && \
	mkdir -p /usr/local/include/skia/modules/skcms/src && \
	cp modules/skcms/*.h /usr/local/include/skia/modules/skcms && \
	cp modules/skcms/src/*.h /usr/local/include/skia/modules/skcms/src && \
	mkdir /usr/local/lib/skia && \
	cp out/Static/*.a /usr/local/lib/skia && \
    \rm -rf /root/skia && \
    \rm -rf /root/depot_tools

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN \
    apt-get update && \
    apt-get install --no-install-recommends -y \
        build-essential \
        ca-certificates \
        curl \
        git \
        gnupg2 \
        gpp \
        libb64-dev \
        libboost-dev \
        libcairo2-dev \
        libfreetype6-dev \
        libgsl-dev \
        libharfbuzz-dev \
        libhyphen-dev \
        libicu-dev \
        libjpeg-turbo8-dev \
        liblapacke-dev \
        libpng-dev \
        libreadline-dev \
        libwebp-dev \
        pkg-config \
        qt5-qmake \
        qtbase5-dev \
        qtbase5-dev-tools \
        qtchooser \
        unzip \
        vim \
        wget \
        zlib1g-dev \
    && \
    rm -rf /var/lib/apt/lists/*

COPY --from=builder /usr/local/ /usr/local

# Install Agner Fog's vcl
# ----------------------------------------------------
RUN \
    cd /root && \
    wget https://github.com/vectorclass/version2/archive/refs/tags/v2.02.01.tar.gz && \
    tar -zxvf v2.02.01.tar.gz && \
    mv version2-2.02.01 /usr/local/include/vcl && \
    \rm -rf v2.02.01.tar.gz

# Install workaround to run as current user
# ----------------------------------------------------
COPY entrypoint.sh /usr/local/bin/entrypoint.sh

RUN \
    chmod +x /usr/local/bin/entrypoint.sh

RUN \
    cd $BUILD_BASE && \
    git clone --branch v0.2 --depth 1 https://github.com/ncopa/su-exec.git && \
    cd su-exec && \
    if [ `git rev-parse --verify HEAD` != 'f85e5bde1afef399021fbc2a99c837cf851ceafa' ]; then exit 1; fi && \
    make && \
    cp su-exec /usr/local/bin/

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

CMD ["/bin/bash", "-l"]
