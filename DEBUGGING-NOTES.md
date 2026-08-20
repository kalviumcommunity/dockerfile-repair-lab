# Debugging Notes

## Before

The original `Dockerfile` was broken in multiple places:

- `FROM node:notfound` used an invalid base image tag.
- `COPY . .` happened before `WORKDIR`, which made the install and runtime paths inconsistent.
- `RUN npm install package-lock.json` was not a valid dependency install step.
- `COPY missing-folder ./missing-folder` referenced a path that does not exist in the repo.
- `CMD ["npm", "run", "production"]` pointed at a script that is not defined in `package.json`.
- `.dockerignore` excluded `src`, even though `app.js` requires `./src/routes`.

## Fixes

- Switched to `node:18-alpine` as a lightweight, valid base image.
- Set `WORKDIR /app` before any copy or install step.
- Copied `package*.json` first and used `npm ci --omit=dev` for cache-friendly, reproducible installs.
- Copied the actual application files: `app.js`, `public/`, and `src/`.
- Replaced the startup command with `CMD ["npm", "start"]`.
- Removed `src` from `.dockerignore` and kept only build noise exclusions.

## Build Output

Attempted validation from this environment failed before Docker could start the build:

```text
ERROR: error during connect: Head "http://%2F%2F.%2Fpipe%2FdockerDesktopLinuxEngine/_ping": open //./pipe/dockerDesktopLinuxEngine: The system cannot find the file specified.
```

That means the Docker Desktop Linux engine is not available in this session, so there is no `Step X/Y` output to capture yet.

## Runtime Output

Not captured yet for the same reason: the container cannot be launched until the Docker engine is available.

## Notes

The repo is prepared for the requested validation steps once Docker Desktop is running:

```bash
docker build -t app:fixed .
docker run -p 8080:8080 app:fixed
```