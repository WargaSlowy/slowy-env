# Conventions

## Terminal working directory

- Jangan jalankan terminal tanpa working directory eksplisit. Selalu pakai `-d ~` / `--working-directory ~` (kitty) atau setara untuk terminal lain.
- Saat meluncurkan `qs -p ...`, jalankan dari `$HOME` (mis. `cd ~ && qs -p ~/.config/quickshell/slowy -d`) agar proses child tidak mewarisi cwd aneh seperti `~/.config`.
- Cek cepat sebelum commit: `grep -rn 'exec_cmd("kitty' --include='*.lua' | grep -v '\-d ~\|--directory'`
