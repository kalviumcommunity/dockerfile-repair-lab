# Dockerfile Repair Evidence

Repository: `dockerfile-repair-lab`
Branch: `fix/dockerfile-build`

## Reproduction and diagnosis
The original Dockerfile contained several independent break families:

| Instruction | Family | Cause |
| --- | --- | --- |
| `FROM node:notfound` | Base image | `node:notfound` is not a published Node image tag, so the base image cannot be pulled. |
| `COPY . .` before `WORKDIR` and `WORKDIR /wrong` | WORKDIR/paths | Source files were copied into the default directory, then later commands ran from an unrelated path. |
| `RUN npm install package-lock.json` | Dependencies | The lockfile is not an npm package argument; the reproducible install command is `npm ci`. |
| `COPY missing-folder ./missing-folder` | Build context | `missing-folder` does not exist in the project context. |
| `CMD ["npm", "run", "production"]` | Startup command | `package.json` defines `start`, not `production`. |
The first attempted `docker build -t app:broken .` was initially blocked by Docker Desktop being stopped:

```text
failed to connect to the docker API at npipe:////./pipe/dockerDesktopLinuxEngine
```

After Docker Desktop became available, the repaired build completed successfully. A first runtime check also confirmed the startup-command diagnosis:
```text
npm error Missing script: "production"
```

## Repairs and optimization

- Changed the base to lightweight `node:22-alpine`, compatible with the package engine requirement (`node >=18`).
- Set `WORKDIR /app` before any file copy.
- Copied `package*.json` first and ran `npm ci --omit=dev` so dependency layers remain cached when only source changes.
- Copied the application source after dependency installation.
- Removed the nonexistent `missing-folder` copy.
- Changed the startup command to `CMD ["npm", "start"]`.
- Expanded `.dockerignore` to exclude dependencies, logs, editor metadata, Git metadata, build output, and local environment files. The `src` directory remains in the build context because the application imports `src/routes.js`.
## Validation evidence

Build command:

```text
docker build -t app:fixed .
```

Result: completed successfully. The final build reused the base image, `WORKDIR`, manifest copy, and `npm ci` layers from cache, then copied the source and exported `app:fixed`.
Runtime command:

```text
docker run --rm --name app-fixed -p 8080:8080 app:fixed
```

Container output:

```text
dockerfile-repair-lab@1.0.0 start
node app.js
Server is running on port 8080
```

HTTP checks while the container was running:

- `curl http://localhost:8080/` returned the `Docker Repair Lab Running Successfully` page.
- `curl http://localhost:8080/api/status` returned `{"status":"ok",...}`.
