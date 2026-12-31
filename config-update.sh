#!/bin/bash
# Copy only the config files of the Ubuntu setup
. "$(dirname "$0")/script/setup-lib.sh"

try copy_config "$CONFIG_DIR/.xprofile" ~/.xprofile
try copy_config "$CONFIG_DIR/ubuntu/.zshrc" ~/.zshrc
try copy_config "$CONFIG_DIR/init.vim" ~/.config/nvim/init.vim

finish
