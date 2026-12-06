# sims-narrator-builds

Encrypted, signed packages for a private home project. No source code here; the packages are useless
without the keys and the password kept by the two PCs that use them.

- Releases `h<N>`: updates, sealed so that only the copies they were made for can open them.
- Release `install`: the whole launcher, sealed with a password, for installing it (or mending it) from
  one line. Every file is checked against a manifest signed by the owner's key before anything is
  written.

## Встановити або полагодити (Install or mend)

PowerShell (Пуск > PowerShell), вставити правою кнопкою миші, Enter:

```
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; irm https://raw.githubusercontent.com/Sheeseburger/sims-narrator-builds/main/install.ps1 | iex
```

Пароль надсилає він. / Пароль присылает он. / He sends the password.

`install.ps1` holds no secret. It checks the Windows signature of Node.js (OpenJS Foundation), then
the owner's ed25519 signature on `install.mjs` (pinned in the script), and runs it.
