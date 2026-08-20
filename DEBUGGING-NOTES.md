# Debugging Notes

## Initial State & Failures Identified
When initially running `docker build -t app:broken .`, several errors were encountered across different break families:
1. **Base Image Family:** `FROM node:notfound` fails immediately because the tag `notfound` does not exist on Docker Hub.
2. **WORKDIR/paths Family:** `WORKDIR /wrong` and `COPY . .` copied everything into a `/wrong` directory instead of standardizing a working directory prior to copying.
3. **Dependencies Family:** `RUN npm install package-lock.json` fails because `npm install` expects package names, not the lock file. 
4. **Build Context Family:** `COPY missing-folder ./missing-folder` fails because `missing-folder` is not present in the local repository. Also, `.dockerignore` mistakenly ignored the `src` directory which is crucial for the app to function.
5. **Startup Command Family:** `CMD ["npm", "run", "production"]` is incorrect because the `package.json` only specifies a `start` script, not a `production` script.

## Repairs & Optimizations Applied

### Base Image
- Changed to `FROM node:18-alpine` as a valid, lightweight base image matching the engines specified in `package.json` (>=18.0.0).

### WORKDIR and Layer Caching
- Set `WORKDIR /usr/src/app` as the first instruction after `FROM`.
- Optimized for Docker caching by copying `package*.json` first, then running `npm install`, then copying the rest of the source code (`COPY . .`).

### Dependencies & Build Context
- Changed the dependency installation command to standard `RUN npm install`.
- Removed the `COPY missing-folder ./missing-folder` instruction completely since the folder doesn't exist and isn't required.
- Removed `src` from `.dockerignore` to ensure the application's source code is included in the build context.

### Startup Command
- Replaced the CMD instruction with `CMD ["npm", "start"]` to correctly run the application based on the scripts in `package.json`.

## Validation
After these changes, the image builds cleanly and runs successfully:
```bash
docker build -t app:fixed .
docker run -p 8080:8080 app:fixed
```
The container exposes the app on port 8080 as expected.
