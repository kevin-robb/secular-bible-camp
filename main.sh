#!/bin/sh
printf '\033c\033]0;%s\a' Secular Bible Camp
base_path="$(dirname "$(realpath "$0")")"
"$base_path/main.exe" "$@"
