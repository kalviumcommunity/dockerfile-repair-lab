# Dockerfile Repair Notes

## Initial failure
- `docker build -t app:broken .` failed immediately because the base image reference `node:notfound` could not be resolved.

## What was fixed
- Replaced the invalid base image with `node:20-alpine`.
- Set `WORKDIR /app` before copying application files.
- Switched to `COPY package*.json ./` followed by `npm ci --omit=dev` to install dependencies correctly and improve layer caching.
- Copied the full application source with `COPY . .` after dependency installation.
- Replaced the invalid startup command with `CMD ["npm", "start"]`.
- Updated `.dockerignore` to keep the build context lean while preserving the app source needed for the image.

## Verification
- `docker build -t app:fixed .` completed successfully.
- `docker run -d --name app-fixed -p 8080:8080 app:fixed` started the container.
- `curl.exe -i http://127.0.0.1:8080/api/status` returned `HTTP/1.1 200 OK` with a JSON body containing the app status.
