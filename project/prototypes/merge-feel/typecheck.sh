#!/bin/sh
# Type-checks the prototype against the iPhone SDK without building or signing it.
cd "$(dirname "$0")" && xcrun --sdk iphoneos swiftc -typecheck -swift-version 6 -default-isolation MainActor \
  -enable-upcoming-feature NonisolatedNonsendingByDefault -enable-upcoming-feature InferIsolatedConformances \
  -target arm64-apple-ios26.0 MergeFeel/*.swift
