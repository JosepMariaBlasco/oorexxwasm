#!/usr/bin/env bash
#/*----------------------------------------------------------------------------*/
#/*                                                                            */
#/* Copyright (c) 2026 Rexx Language Association. All rights reserved.         */
#/*                                                                            */
#/* This program and the accompanying materials are made available under       */
#/* the terms of the Common Public License v1.0 which accompanies this         */
#/* distribution. A copy is also available at the following address:           */
#/* https://www.oorexx.org/license.html                                        */
#/*                                                                            */
#/* Redistribution and use in source and binary forms, with or                 */
#/* without modification, are permitted provided that the following            */
#/* conditions are met:                                                        */
#/*                                                                            */
#/* Redistributions of source code must retain the above copyright             */
#/* notice, this list of conditions and the following disclaimer.              */
#/* Redistributions in binary form must reproduce the above copyright          */
#/* notice, this list of conditions and the following disclaimer in            */
#/* the documentation and/or other materials provided with the distribution.   */
#/*                                                                            */
#/* Neither the name of Rexx Language Association nor the names                */
#/* of its contributors may be used to endorse or promote products             */
#/* derived from this software without specific prior written permission.      */
#/*                                                                            */
#/* THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS        */
#/* "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT          */
#/* LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS          */
#/* FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT   */
#/* OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,      */
#/* SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED   */
#/* TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA,        */
#/* OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY     */
#/* OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING    */
#/* NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS         */
#/* SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.               */
#/*                                                                            */
#/*----------------------------------------------------------------------------*/
set -euo pipefail

# TOOLCHAIN: the "upstream" directory of an emsdk installation (with
# emscripten/ and bin/), or an extracted official wasm-binaries.tar.xz (whose
# top level contains install/)
# The ooRexx tree: $OOREXX (default $ORX_WASM_WORK/oorexx, ORX_WASM_WORK
# default: the directory that holds this repository).  The build is what CMake-build-readme.txt (item 5) of
# the patched tree says, with a toolchain given by path instead of emsdk_env.sh,
# and BUILD/.emscripten, which wasm/build-{node,web,test}.sh use.
if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "usage: $0 TOOLCHAIN [build-dir]   (TOOLCHAIN: emsdk/upstream or extracted wasm-binaries)" >&2
  exit 2
fi

TC=$(cd "$1" && pwd)
[[ -x "$TC/emscripten/emcc" ]] || TC=$TC/install
ORX_WASM_WORK=${ORX_WASM_WORK:-$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/../.." && pwd)}
SRC=$(cd "${OOREXX:-$ORX_WASM_WORK/oorexx}" && pwd)
BUILD=${2:-"$SRC/build-wasm"}
mkdir -p "$BUILD"
BUILD=$(cd "$BUILD" && pwd)
NODE=$(command -v node)

if [[ ! -x "$TC/emscripten/emcc" ]]; then
  echo "no emscripten/emcc under $1 (or $1/install)" >&2
  exit 2
fi

cat > "$BUILD/.emscripten" <<CFG
LLVM_ROOT = '$TC/bin'
BINARYEN_ROOT = '$TC'
EMSCRIPTEN_ROOT = '$TC/emscripten'
NODE_JS = ['$NODE']
CFG

export EM_CONFIG="$BUILD/.emscripten"
export PATH="$TC/bin:$TC/emscripten:$PATH"

emcmake cmake -S "$SRC" -B "$BUILD" \
  -C "$SRC/cmake/wasm-emscripten-6.0.12-cache.cmake" \
  -DCMAKE_BUILD_TYPE=Release \
  -DORX_ENABLE_IPO=OFF
# class_files: the .cls of the extensions and the samples support files
# (complex.cls, pipe.cls, jabberwocky.txt, ...) the test suite expects
cmake --build "$BUILD" --target rexx_exe class_files -j"${JOBS:-4}"

echo
echo "WASM runtime built in $BUILD/bin"
ls -lh "$BUILD/bin/rexx.js" "$BUILD/bin/rexx.wasm" "$BUILD/bin/rexx.data" "$BUILD/bin/rexx.img"
