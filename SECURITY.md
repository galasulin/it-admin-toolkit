# Security

## Reporting a problem

Please use **Security → Report a vulnerability** on this repository (a private report), or open an issue without exploit details if that option is not available. Include the version from the sidebar and the steps. Only the latest version is supported.

## How the app is protected

| Risk | What the app does |
|---|---|
| Another computer reaches the server | It listens on `127.0.0.1` only |
| A web page in your browser reaches the server | Session token in a header on every request, exact `Host` check, JSON only |
| Another program reads the token from a command line | The address carries a one-time code (60 seconds, one use). The token is never in an address or a command line |
| A standard user replaces code that runs as administrator | `Install.cmd` puts the program in `Program Files` and the data in a folder that only administrators can write |
| A result is opened as an Excel formula | Values that start with `=`, `+`, `-` or `@` are saved as text |
| Passwords and keys stay on the disk | Results are not logged. Sensitive ones are kept in memory for five minutes and are saved to a file only after a second confirmation |

## Known limits

- **A portable run is less protected.** The folder you extracted is usually writable by your own user, so any program of that user can change the scripts before you approve the administrator prompt. Install it for regular use.
- **Programs that already run as your user** can read your screen and your browser profile. The app does not defend against them.
- **The scripts are not signed.** They start with `-ExecutionPolicy Bypass` for that process only. A Group Policy that requires signed scripts blocks the app.
- **The VirusTotal key** is stored as text in `config.json`. After an install, administrators and the installing user can read that file.
- **Tools that change something** run with your permissions on the target. Read the confirmation window before you approve it.
