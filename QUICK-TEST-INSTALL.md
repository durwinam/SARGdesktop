# Quick HTTP/IP test install

For a fast smoke test on a Debian/Ubuntu VPS. The script downloads the **complete tracked source archive** from this repository's `dev` branch into `/opt/sargdesktop/source`, then installs the prototype Economy API as a systemd service.

## One-command test install

Run this on the VPS:

```bash
curl -fsSL https://raw.githubusercontent.com/durwinam/SARGdesktop/dev/quick-install.sh | sudo bash -s -- --test-http
```

Optional custom port:

```bash
curl -fsSL https://raw.githubusercontent.com/durwinam/SARGdesktop/dev/quick-install.sh | sudo bash -s -- --test-http --port 8787
```

After installation, open:

- `http://SERVER_IP:8787/docs` — interactive API docs
- `http://SERVER_IP:8787/healthz` — health check

If UFW is active, allow the test port explicitly: `sudo ufw allow 8787/tcp`. Also check the VPS provider firewall/security group.

## What it downloads and installs

- Complete tracked repository source archive: `/opt/sargdesktop/source`
- API source: `/opt/sargdesktop/backend`
- Python environment: `/opt/sargdesktop/venv`
- SQLite test database: `/opt/sargdesktop/data/sarg.sqlite3`
- Generated test secrets: `/opt/sargdesktop/.env`
- systemd service: `sarg-economy`

Useful commands:

```bash
sudo systemctl status sarg-economy
sudo journalctl -u sarg-economy -f
sudo systemctl restart sarg-economy
sudo cat /opt/sargdesktop/.env
```

The installer intentionally does not alter firewall rules. It does not download Git history or Git submodule contents; it downloads all files tracked in the repository archive at the selected branch.

## Important: test mode only

This mode binds to `0.0.0.0` and exposes the API over unencrypted HTTP so it can be tested by server IP. Use only a temporary test VPS and test data. Do not use real accounts, passwords, payment receipts, or payment transactions. The current backend is a prototype with shared client-token authentication and client-supplied user IDs. It is not production-ready. For public production use, deploy behind HTTPS and implement trusted per-user authentication first.

Uninstall the test service:

```bash
sudo systemctl disable --now sarg-economy
sudo rm -f /etc/systemd/system/sarg-economy.service
sudo systemctl daemon-reload
```

Remove `/opt/sargdesktop` only after preserving any test data you need.
