#!/usr/bin/env bash
export GPG_TTY=$(tty)
echo "test" | gpg --armor --encrypt --recipient zkronin@proton.me | gpg --decrypt
