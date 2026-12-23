#!/bin/bash

qemu-system-i386 \
  -drive format=raw,file=./bin/os.iso \
  -boot order=c \
  "$@"