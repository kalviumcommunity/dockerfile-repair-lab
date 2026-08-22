# Dockerfile Repair Lab - Debugging Notes

## 📋 Summary of Repair Work
This repository contained a broken `Dockerfile` and `.dockerignore` setup that prevented the Node.js Express application from building and running inside a Docker container. 

All 5 planted failure families were systematically diagnosed, repaired, optimized, and validated.

---

## 🔍 Detailed Breakdown of Failure Families & Fixes

### 1. Base Image Failure
- **Failing Instruction:** `FROM node:notfound`
- **Break Family:** Base Image
- **Error Observed:** `manifest for node:notfound not found: manifest unknown`
- **Root Cause:** The tag `notfound` does not exist in the official Docker Hub repository for Node.js.
- **Fix Applied:** Updated base image tag to `FROM node:20-alpine`, choosing a lightweight Alpine-based distribution for faster builds and smaller container footprint.

### 2. WORKDIR & Layer Caching Order
- **Failing Instruction:** `COPY . .` followed by `WORKDIR /wrong`
- **Break Family:** WORKDIR / Layer Caching
- **Root Cause:** Files were copied before defining `WORKDIR`, writing files into `/` or `/wrong`. Additionally, copying all source files before running `npm install` invalidates Docker layer caching whenever any source file changes.
- **Fix Applied:** Set `WORKDIR /app` at the top. Placed `COPY package.json package-lock.json ./` before dependency installation so layer cache is preserved when application source code updates.

### 3. Dependency Installation Failure
- **Failing Instruction:** `RUN npm install package-lock.json`
- **Break Family:** Dependencies
- **Error Observed:** `npm ERR! code E404 404 Not Found - GET https://registry.npmjs.org/package-lock.json`
- **Root Cause:** `npm install package-lock.json` treats `package-lock.json` as an npm package name rather than a lockfile.
- **Fix Applied:** Changed command to `RUN npm ci` to perform an exact, clean installation based on `package-lock.json`.

### 4. Build Context & `.dockerignore` Exclusion Failure
- **Failing Instruction:** `COPY missing-folder ./missing-folder` and `src` listed in `.dockerignore`
- **Break Family:** Build Context
- **Error Observed:** `COPY failed: file not found in build context: missing-folder` and runtime `Cannot find module './routes'`
- **Root Cause:** `missing-folder` did not exist in the context repository. Additionally, `.dockerignore` had `src` listed, which excluded `src/routes.js` and `src/utils.js` from the image context.
- **Fix Applied:** Removed `COPY missing-folder ./missing-folder` from `Dockerfile`. Removed `src` from `.dockerignore` to allow application modules to be copied.

### 5. Runtime Startup Command Failure
- **Failing Instruction:** `CMD ["npm", "run", "production"]`
- **Break Family:** Startup Command / Runtime
- **Error Observed:** `npm ERR! missing script: production`
- **Root Cause:** `package.json` defines `"scripts": { "start": "node app.js" }` and has no `"production"` script.
- **Fix Applied:** Changed runtime start command to `CMD ["npm", "start"]`.

---

## ⚡ Build Optimizations Applied
1. **Lightweight Base Image:** Switched from bloated default image to `node:20-alpine`, keeping image size minimal and reducing security surface area.
2. **Layer Caching Optimization:** Manifests (`package.json` and `package-lock.json`) are copied and installed in separate steps before copying application code (`COPY . .`), maximizing cache hits during development iterations.
3. **Clean `.dockerignore`:** Excluded unnecessary development artifacts (`node_modules`, `.git`, `.env`) while preserving source code (`src/`).

---

## 🧪 Verification Commands & Output

### 1. Build Verification
```bash
docker build -t app:fixed .
```
**Result:** Successfully built container image `app:fixed` with zero errors.

### 2. Runtime & Port Verification
```bash
docker run -d -p 8080:8080 --name app-test app:fixed
curl http://localhost:8080/api/status
```
**Result:** Container starts cleanly and returns:
```json
{
  "status": "ok",
  "timestamp": "2026-08-22T10:50:00.000Z",
  "environment": "development"
}
```
