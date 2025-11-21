# Base archlinux system
# ----------------------------------------------------
FROM archlinux:base-devel
RUN pacman -Syyu --noconfirm

# Add mingw64 repository
# ----------------------------------------------------
RUN <<EOF cat >> /etc/pacman.conf
[ownstuff]
Server = https://ftp.f3l.de/~martchus/\$repo/os/\$arch
Server = https://martchus.dyn.f3l.de/repo/arch/\$repo/os/\$arch
EOF
RUN pacman-key --init && \
    pacman-key --keyserver keyserver.ubuntu.com --recv-keys B9E36A7275FC61B464B67907E06FE8F53CDC6A4C && \
    pacman-key --finger    B9E36A7275FC61B464B67907E06FE8F53CDC6A4C && \
    pacman-key --lsign-key B9E36A7275FC61B464B67907E06FE8F53CDC6A4C && \
    pacman -Sy

# Install toolchain
# ----------------------------------------------------
RUN pacman -S --noconfirm \
    git wget wine \
    mingw-w64-gcc \
    mingw-w64-pkg-config

# Install external prebuilt dependencies
# ----------------------------------------------------
RUN pacman -S --noconfirm \
    mingw-w64-qt6 \
    mingw-w64-boost \
    mingw-w64-fontconfig \
    mingw-w64-harfbuzz-icu \
    mingw-w64-cairo

RUN pacman -S --noconfirm qt6-base

# Install Lua 5.3.6 compiled for C++
# ----------------------------------------------------
RUN cd /root && \
    wget https://www.lua.org/ftp/lua-5.3.6.tar.gz && \
    tar -zxvf lua-5.3.6.tar.gz && \
    cd /root/lua-5.3.6 && \
    make -j$(nproc) \
        CC=x86_64-w64-mingw32-g++ \
        MYCFLAGS="-O2 -x c++" \
        AR="x86_64-w64-mingw32-ar rcs" \
        RANLIB=x86_64-w64-mingw32-ranlib \
        STRIP=x86_64-w64-mingw32-strip \
        mingw && \
    make \
        INSTALL_TOP=/usr/x86_64-w64-mingw32 \
        TO_BIN="lua.exe luac.exe lua53.dll" \
        TO_LIB="liblua.a" \
        install && \
    cd /root && \
    rm -rf /root/lua-5.3.6

# Install b64
RUN cd /root && \
    git clone --depth 1 https://github.com/libb64/libb64.git && \
    cd libb64 && \
    make \
        CC=x86_64-w64-mingw32-gcc \
        CXX=x86_64-w64-mingw32-g++ \
        AR="x86_64-w64-mingw32-ar" \
        all_src && \
    cp src/libb64.a /usr/x86_64-w64-mingw32/lib/ && \
    cp -R include/b64 /usr/x86_64-w64-mingw32/include/ && \
    cd /root && \
    rm -rf /root/lib64


# Install workaround to run as current user
# ----------------------------------------------------
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh
RUN cd $BUILD_BASE && \
    git clone --branch v0.2 --depth 1 https://github.com/ncopa/su-exec.git && \
    cd su-exec && \
    if [ `git rev-parse --verify HEAD` != 'f85e5bde1afef399021fbc2a99c837cf851ceafa' ]; then exit 1; fi && \
    make && \
    cp su-exec /usr/local/bin/
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/bin/bash", "-l"]
