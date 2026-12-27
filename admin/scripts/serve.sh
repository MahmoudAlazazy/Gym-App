#!/bin/sh
# Serve the production build on 4173 for the screenshot script.
cd "$(dirname "$0")/.." && exec npx vite preview --port 4173 --strictPort
