# Dockerfile Repair Notes

## Initial failure

`docker build -t app:broken .` failed on the first step with:

- `ERROR [internal] load metadata for docker.io/library/node:notfound`
- `Dockerfile:1`

## Root causes

- Invalid base image tag: `node:notfound`
- Incorrect working directory setup: `WORKDIR /wrong` after copying files
- Broken dependency install: `npm install package-lock.json`
- Invalid copy instruction: `COPY missing-folder ./missing-folder`
- Wrong startup command: `npm run production`
- Overly aggressive ignore rule: `.dockerignore` excluded `src`, which the app needs at runtime

## Fixes applied

- Switched to a lightweight supported base image: `node:20-alpine`
- Set `WORKDIR /app` before copying files
- Copied `package*.json` first and installed dependencies with `npm ci --omit=dev`
- Copied the full source tree after dependencies were installed
- Removed the bad `COPY missing-folder` instruction
- Corrected the startup command to `npm start`
- Removed `src` from `.dockerignore` so the app's route modules are included in the image

## Validation

- `docker build -t app:fixed .`
- `docker run -p 8080:8080 app:fixed`

The container should serve the success page at `http://localhost:8080` and the API route at `/api/status`.