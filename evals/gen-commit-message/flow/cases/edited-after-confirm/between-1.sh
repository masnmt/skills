#!/usr/bin/env bash
# 確認を出した後に、利用者がエディタで上限を変えた
sed -i "s/^MAX_NOTES = 100$/MAX_NOTES = 300/" notes/config.py
