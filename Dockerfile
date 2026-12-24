FROM debian:bookworm

ARG railway_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG RAILWAY_RELEASE

RUN mkdir -p /output/DEBIAN

# Upstream's static musl binary, extracted by build_debian.sh. It goes alone
# into /usr/bin, where upstream's install-method detection classifies it as a
# system package and never replaces it itself (updates come through apt).
COPY ${RAILWAY_RELEASE}/railway /output/usr/bin/railway
RUN mkdir -p /output/usr/share/doc/railwayapp

COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/railwayapp/
COPY output/changelog.Debian /output/usr/share/doc/railwayapp/
COPY output/README.md /output/usr/share/doc/railwayapp/

RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/railwayapp/changelog.Debian
RUN sed -i "s/railway_VERSION/$railway_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control

# Normalise modes: COPY keeps the build host's (a 002 umask makes files group-writable)
RUN chmod -R u=rwX,go=rX /output && chmod 755 /output/usr/bin/railway /output/DEBIAN/postinst

RUN dpkg-deb -Zxz --build /output /railwayapp_${FULL_VERSION}.deb
