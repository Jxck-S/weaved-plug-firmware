# Home Assistant's Matter Server next to the emulator, for the pairing tests
FROM plugqemu
RUN apt-get update -qq && apt-get install -y -qq python3-venv iproute2 iputils-ping libnl-3-200 libnl-route-3-200 zbar-tools >/dev/null && python3 -m venv /v && /v/bin/pip -q install --no-cache-dir 'python-matter-server[server]==8.1.2' && rm -rf /var/lib/apt/lists/*
# the test makers' root certificates, fetched once so that the tests are quick and repeatable
RUN mkdir -p /creds /data && /v/bin/python -c 'import asyncio,pathlib; from matter_server.server.helpers.paa_certificates import fetch_certificates as f; print(asyncio.run(f(pathlib.Path("/creds"), fetch_test_certificates=True, fetch_production_certificates=False)))' && ls /creds | wc -l
