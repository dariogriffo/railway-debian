#!/bin/bash
railway_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

SUPPORTED="amd64, arm64, armhf, i386"

if [ -z "$railway_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <railway_version> <build_version> [architecture]"
    echo "Example: $0 5.91.2 1 arm64"
    echo "Example: $0 5.91.2 1 all    # Build for all architectures"
    echo "Supported architectures: $SUPPORTED, all"
    exit 1
fi

# Debian architecture -> upstream's Rust target triple. Every Linux build
# upstream publishes for these is a static musl binary: no Depends at all.
get_railway_target() {
    case "$1" in
        "amd64") echo "x86_64-unknown-linux-musl" ;;
        "arm64") echo "aarch64-unknown-linux-musl" ;;
        "armhf") echo "arm-unknown-linux-musleabihf" ;;
        "i386")  echo "i686-unknown-linux-musl" ;;
        *)       echo "" ;;
    esac
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local target railway_release

    target=$(get_railway_target "$build_arch")
    if [ -z "$target" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: $SUPPORTED"
        return 1
    fi
    railway_release="railway-v${railway_VERSION}-${target}"

    echo "Building for architecture: $build_arch using $railway_release"

    # Clean up any previous builds for this architecture
    rm -rf "$railway_release" || true
    rm -f "${railway_release}.tar.gz" || true

    if ! wget -q "https://github.com/railwayapp/cli/releases/download/v${railway_VERSION}/${railway_release}.tar.gz"; then
        echo "❌ Failed to download railway for $build_arch"
        return 1
    fi

    # The tarball holds the bare binary at its top level
    mkdir -p "$railway_release"
    if ! tar -xzf "${railway_release}.tar.gz" -C "$railway_release"; then
        echo "❌ Failed to extract railway for $build_arch"
        return 1
    fi
    rm -f "${railway_release}.tar.gz"

    if [ ! -f "$railway_release/railway" ]; then
        echo "❌ Unexpected tarball layout: $railway_release/railway not found"
        return 1
    fi

    # One package for every suite: upstream ships one binary per architecture,
    # so only the old ~<suite> version suffix ever differed. The fixed ~griffo
    # keeps it below the distro's own build of the same version.
    FULL_VERSION="$railway_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "railwayapp-$build_arch" \
        --build-arg railway_VERSION="$railway_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg RAILWAY_RELEASE="$railway_release"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "railwayapp-$build_arch")"
    if ! docker cp "$id:/railwayapp_$FULL_VERSION.deb" - > "./railwayapp_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./railwayapp_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # Clean up extracted directory
    rm -rf "$railway_release" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building railwayapp $railway_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # Every Linux build upstream publishes that the mirror carries
    ARCHITECTURES=("amd64" "arm64" "armhf" "i386")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la railwayapp_*.deb
else
    # Build for single architecture
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi
