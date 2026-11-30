# HTTP Authentication

Darkstat decides whether to require authentication separately for each HTTP
listener, based on the address it binds to.

## Which listeners require a password

- IPv4 loopback addresses in `127.0.0.0/8` and IPv6 loopback `::1` do not
  require authentication.
- Every other address requires authentication, including private LAN,
  link-local, wildcard (`0.0.0.0` or `::`), and public addresses.
- If any listener requires authentication and no API key is configured, darkstat
  warns at startup. It still starts, but requests to protected listeners
  receive `401 Unauthorized`.

Authentication is checked before route handling, so it covers the UI, host
pages, static assets, `/json`, `/metrics`, and `/graphs.xml` alike. The service
does not create a server-side login session or define a credential lifetime:
each request must include valid HTTP Basic credentials. Whether a browser asks
again depends on its own credential caching behavior.

## Configure the API key

The `API_KEY` setting and `--api-key-md5` option take the MD5 digest of the
password. Clients send the password through HTTP Basic authentication; the
username is ignored. The configured digest must contain exactly 32 hexadecimal
characters. Invalid values cause startup to fail.

Generate the digest without a trailing newline in the password:

```sh
printf '%s' 'your-password' | md5sum
```

For example, the password `1234` produces:

```text
81dc9bdb52d04dc20036dbd8313ed055  -
```

Use the first 32 characters as `API_KEY`. Do not put the plaintext password in
the config file. The package's default bind is loopback-only and its default
`API_KEY` is blank; if you add any non-loopback bind, configure a valid digest.

## Transport security

The embedded web server serves plain HTTP; Basic authentication encodes the
password but does not encrypt it. Use the UI only on a trusted network, or put
it behind a TLS-terminating reverse proxy and restrict direct access to
darkstat. The MD5 digest is a compatibility mechanism, not a modern password
storage format, so choose a strong password and protect access to the config
file.
