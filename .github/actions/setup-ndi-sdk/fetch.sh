#!/usr/bin/env bash
# Fetches the files of the NDI SDK that the wheels are built from.
#
# Usage: NDI_SDK_TOKEN=... fetch.sh <Linux|macOS|Windows> <destination>
#
# NDI_SDK_TOKEN is a deploy token of the repository for that OS. GitLab checks its
# username too, so it has to be created with the one below.
#
# To move to another SDK version, update the three commits below.
set -euo pipefail

export NDI_SDK_USERNAME=ndi-python-ci
os=$1
dest=$2

# NDI SDK 6.4.0.2
case $os in
  Linux)
    repo=ndisdk_linux
    commit=32b5190cedc372dff3eb4e1e4edc00d17f97f7f8
    files='/include/
/licenses/libndi_licenses.txt
/lib/x86_64-linux-gnu/libndi.so*
/lib/aarch64-rpi4-linux-gnueabi/libndi.so*
/lib/arm-rpi4-linux-gnueabihf/libndi.so*'
    ;;
  macOS)
    repo=ndisdk_mac
    commit=69eacaea68ead83b3b0c0cbbae35908a4c8b2d89
    files='/include/
/licenses/libndi_licenses.txt
/lib/macOS/libndi.dylib'
    ;;
  Windows)
    repo=ndisdk_windows
    commit=5d2c38233cc3756664c4c2af2193dd6368d0c652
    files='/Include/
/Bin/x64/Processing.NDI.Lib.x64.dll
/Bin/x64/Processing.NDI.Lib.Licenses.txt
/Lib/x64/Processing.NDI.Lib.x64.lib'
    ;;
  *)
    echo "unknown OS: $os" >&2
    exit 1
    ;;
esac

if [ -z "${NDI_SDK_TOKEN:-}" ]; then
  echo "::error::The NDI_SDK_TOKEN secret for $os is not set. Pull requests from forks cannot read it and need a cached SDK."
  exit 1
fi

# Hand the token to git, and to git-lfs through it, without writing it to disk.
# The empty helper drops any configured on the machine.
export NDI_SDK_TOKEN GIT_TERMINAL_PROMPT=0
export GIT_CONFIG_COUNT=2
export GIT_CONFIG_KEY_0=credential.helper GIT_CONFIG_VALUE_0=
export GIT_CONFIG_KEY_1=credential.https://gitlab.com.helper
# shellcheck disable=SC2016
export GIT_CONFIG_VALUE_1='!f() { if [ "$1" = get ]; then echo "username=$NDI_SDK_USERNAME"; echo "password=$NDI_SDK_TOKEN"; fi; }; f'

git init --quiet "$dest"
cd "$dest"
git lfs install --local
git remote add origin "https://gitlab.com/buresu/$repo.git"
# Check out only these files, as the whole SDK holds gigabytes of LFS objects.
# The list goes through stdin since Git Bash would rewrite arguments like /Lib.
git sparse-checkout set --no-cone --stdin <<< "$files"
git fetch --quiet --depth 1 origin "$commit"
git checkout --quiet FETCH_HEAD
rm -rf .git
