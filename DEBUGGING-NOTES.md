# Dockerfile Repair Debugging Notes

## Reproduce

Command attempted:

```bash
docker build -t app:broken .
```

The original Dockerfile fails sequentially because it starts with a missing base image tag:

```Dockerfile
FROM node:notfound
```

After that first failure is repaired, the next planted failures are the wrong working directory, broken dependency command, a missing build-context folder, `.dockerignore` excluding app source, and a startup command for a script that does not exist.

## Failures Diagnosed

| Broken instruction | Break family | Problem | Repair |
| --- | --- | --- | --- |
| `FROM node:notfound` | Base image | The `notfound` Node image tag does not exist, so Docker cannot pull a base image. | Changed to `node:18-slim`, which satisfies the app's `node >=18` engine and keeps the image smaller. |
| `COPY . .` before `WORKDIR /wrong` | WORKDIR / paths and cache ordering | Files were copied into the image root, then commands ran from `/wrong`, where `package.json` was not present. Copying all source before installing dependencies also invalidated the install layer on every source change. | Set `WORKDIR /app` before copy/install and copied `package*.json` first. |
| `RUN npm install package-lock.json` | Dependencies | `npm install package-lock.json` tries to install a package named from the lockfile path instead of installing project dependencies reproducibly. | Replaced with `npm ci --omit=dev`, using the committed lockfile. |
| `COPY missing-folder ./missing-folder` | Build context | `missing-folder` is not present in the repository, so the build would fail with a file-not-found-in-context error. | Removed the invalid copy. The app only needs `app.js`, `src/`, `public/`, and package manifests. |
| `CMD ["npm", "run", "production"]` | Startup command | `package.json` only defines a `start` script. The container would build and then exit because `production` does not exist. | Changed to `CMD ["npm", "start"]`. |

## Optimization

- Uses `node:18-slim` instead of a missing or oversized base image.
- Copies `package*.json` before application source so dependency installation is cached unless dependencies change.
- Uses `npm ci --omit=dev` for reproducible production dependency installation.
- Adds `.dockerignore` to keep `node_modules`, `.git`, logs, and local-only files out of the build context.

## Validation Evidence

Commands run after repair on 2026-09-25:

```bash
docker build -t app:fixed .
docker run --name dockerfile-repair-lab-fixed -p 8080:8080 app:fixed
```

Build result:

```text
#0 building with "desktop-linux" instance using docker driver
...
naming to docker.io/library/app:fixed done
DONE
```

Runtime log:

```text
> dockerfile-repair-lab@1.0.0 start
> node app.js

Server is running on port 8080
```

HTTP checks:

```text
GET http://localhost:8080 -> 200
GET http://localhost:8080/api/status -> {"status":"ok","timestamp":"2026-09-25T03:59:19.874Z","environment":"development"}
```

The container was stopped and removed after validation:

```bash
docker stop dockerfile-repair-lab-fixed
docker rm dockerfile-repair-lab-fixed
```
