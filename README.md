# encode-oven-pub

Automated ffmpeg encoding via GitHub Actions. Job payloads arrive
AES-256-encrypted on per-job branches (`job-<id>`), are decrypted only
inside the ephemeral runner with a repository secret, built, and
returned as a run artifact. No plaintext job assets are stored in this
repository.
